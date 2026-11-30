//! Where pack files live: an S3-compatible bucket or a local directory (the default), both
//! through `object_store`. Keys are content hashes, so a file never changes once written.

use futures_util::stream::BoxStream;
use futures_util::StreamExt;
use object_store::aws::AmazonS3Builder;
use object_store::buffered::BufWriter;
use object_store::local::LocalFileSystem;
use object_store::path::Path as Key;
use object_store::{ObjectStore, ObjectStoreExt};
use std::sync::Arc;
use tokio::io::AsyncWriteExt;

pub use object_store::Error;

/// S3 settings (path-style URLs, so any S3-compatible store works).
#[derive(Clone, Debug, Default)]
pub struct S3 {
    /// e.g. http://seaweedfs:8333; empty = AWS itself.
    pub endpoint: String,
    pub region: String,
    pub bucket: String,
    pub access_key: String,
    pub secret_key: String,
}

#[derive(Clone)]
pub struct Storage {
    store: Arc<dyn ObjectStore>,
    /// For logs and the admin panel: "s3 http://…/bucket" or "dir /path".
    pub what: String,
    /// Where stored packs are kept unpacked (`packs::unpacked`): a folder next to the store's ("store" ->
    /// "store-unpacked"); with S3, ./pack-cache. A cache: it may go at any time.
    pub cache: std::path::PathBuf,
}

/// The object's key: `<content_hash>.cardpack`.
pub fn key(content_hash: &str) -> Key {
    Key::from(format!("{content_hash}.cardpack"))
}

impl Storage {
    /// A local directory (created if missing).
    pub fn dir(path: &std::path::Path) -> Result<Storage, String> {
        std::fs::create_dir_all(path).map_err(|e| format!("{}: {e}", path.display()))?;
        let abs = path.canonicalize().map_err(|e| format!("{}: {e}", path.display()))?;
        let fs = LocalFileSystem::new_with_prefix(&abs).map_err(|e| e.to_string())?;
        let name = abs.file_name().map_or("store".into(), |n| n.to_string_lossy().to_string());
        Ok(Storage { store: Arc::new(fs), what: format!("dir {}", abs.display()), cache: abs.with_file_name(format!("{name}-unpacked")) })
    }

    pub fn s3(c: &S3) -> Result<Storage, String> {
        let mut b = AmazonS3Builder::new()
            .with_bucket_name(&c.bucket)
            .with_region(if c.region.is_empty() { "us-east-1" } else { &c.region })
            .with_access_key_id(&c.access_key)
            .with_secret_access_key(&c.secret_key)
            .with_virtual_hosted_style_request(false);
        if !c.endpoint.is_empty() {
            b = b.with_endpoint(&c.endpoint).with_allow_http(c.endpoint.starts_with("http://"));
        }
        let s3 = b.build().map_err(|e| e.to_string())?;
        let at = if c.endpoint.is_empty() { "aws".into() } else { c.endpoint.trim_end_matches('/').to_string() };
        Ok(Storage { store: Arc::new(s3), what: format!("s3 {at}/{}", c.bucket), cache: "pack-cache".into() })
    }

    /// Copies a local file in (multipart when large).
    pub async fn put_file(&self, content_hash: &str, file: &std::path::Path) -> Result<(), Error> {
        let mut src = tokio::fs::File::open(file).await.map_err(|e| Error::Generic { store: "file", source: Box::new(e) })?;
        let mut w = BufWriter::new(self.store.clone(), key(content_hash));
        let r = async {
            tokio::io::copy(&mut src, &mut w).await?;
            w.shutdown().await
        }
        .await;
        if let Err(e) = r {
            let _ = w.abort().await;
            return Err(Error::Generic { store: "upload", source: Box::new(e) });
        }
        Ok(())
    }

    pub async fn put_bytes(&self, content_hash: &str, bytes: Vec<u8>) -> Result<(), Error> {
        self.store.put(&key(content_hash), bytes.into()).await.map(|_| ())
    }

    /// The whole file (at most `limit` bytes).
    pub async fn read(&self, content_hash: &str, limit: u64) -> Result<Vec<u8>, Error> {
        self.read_key(&key(content_hash), limit).await
    }

    /// Other files (a problem report's picture and voice) by their path in the store.
    pub async fn put_path(&self, path: &str, bytes: Vec<u8>) -> Result<(), Error> {
        self.store.put(&Key::from(path), bytes.into()).await.map(|_| ())
    }

    pub async fn read_path(&self, path: &str, limit: u64) -> Result<Vec<u8>, Error> {
        self.read_key(&Key::from(path), limit).await
    }

    /// Gone already is fine.
    pub async fn delete_path(&self, path: &str) -> Result<(), Error> {
        match self.store.delete(&Key::from(path)).await {
            Err(Error::NotFound { .. }) => Ok(()),
            r => r,
        }
    }

    async fn read_key(&self, k: &Key, limit: u64) -> Result<Vec<u8>, Error> {
        let r = self.store.get(k).await?;
        let (size, mut s) = (r.meta.size, r.into_stream());
        if size > limit {
            return Err(Error::Generic { store: "read", source: format!("{size} bytes, more than {limit}").into() });
        }
        let mut out = Vec::with_capacity(size as usize);
        while let Some(c) = s.next().await {
            out.extend_from_slice(&c?);
        }
        Ok(out)
    }

    /// The file (at most `limit` bytes) as a temp file of its own, already unlinked: gone when closed.
    /// It never comes into memory whole (a pack is up to 1 GiB, the server runs in a few hundred MB).
    /// ponytail: unlink-while-open, so on Windows the temp file stays behind.
    pub async fn read_file(&self, content_hash: &str, limit: u64) -> Result<std::io::BufReader<std::fs::File>, Error> {
        let io = |e: std::io::Error| Error::Generic { store: "temp file", source: Box::new(e) };
        let (size, mut s) = self.get(content_hash).await?;
        if size > limit {
            return Err(Error::Generic { store: "read", source: format!("{size} bytes, more than {limit}").into() });
        }
        let mut name = [0u8; 12];
        rand::RngCore::fill_bytes(&mut rand::rngs::OsRng, &mut name);
        let path = std::env::temp_dir().join(format!("chs-read-{}.cardpack", name.iter().map(|b| format!("{b:02x}")).collect::<String>()));
        let mut f = tokio::fs::File::options().read(true).write(true).create_new(true).open(&path).await.map_err(io)?;
        let _ = std::fs::remove_file(&path);
        while let Some(c) = s.next().await {
            f.write_all(&c?).await.map_err(io)?;
        }
        f.flush().await.map_err(io)?;
        let mut f = f.into_std().await;
        std::io::Seek::rewind(&mut f).map_err(io)?;
        Ok(std::io::BufReader::new(f))
    }

    pub async fn exists(&self, content_hash: &str) -> Result<bool, Error> {
        match self.store.head(&key(content_hash)).await {
            Ok(_) => Ok(true),
            Err(Error::NotFound { .. }) => Ok(false),
            Err(e) => Err(e),
        }
    }

    /// The file as a stream of chunks, with its size.
    pub async fn get(&self, content_hash: &str) -> Result<(u64, BoxStream<'static, Result<axum::body::Bytes, Error>>), Error> {
        let r = self.store.get(&key(content_hash)).await?;
        Ok((r.meta.size, r.into_stream()))
    }

    /// (bytes, files) of everything stored.
    pub async fn usage(&self) -> Result<(u64, u64), Error> {
        let mut s = self.store.list(None);
        let (mut bytes, mut files) = (0, 0);
        while let Some(m) = s.next().await {
            bytes += m?.size;
            files += 1;
        }
        Ok((bytes, files))
    }

    /// Gone already is fine.
    pub async fn delete(&self, content_hash: &str) -> Result<(), Error> {
        match self.store.delete(&key(content_hash)).await {
            Err(Error::NotFound { .. }) => Ok(()),
            r => r,
        }
    }
}
