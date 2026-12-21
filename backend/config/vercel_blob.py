"""Stockage Django sur Vercel Blob (fichiers publics), sans dépendance JavaScript.

Reproduit les appels HTTP du SDK officiel @vercel/blob (API version 13) :
  - envoi : PUT https://vercel.com/api/blob/?pathname=<chemin>
  - suppression : POST https://vercel.com/api/blob/delete {"urls": [...]}
Le jeton BLOB_READ_WRITE_TOKEN est ajouté par Vercel quand un magasin Blob est
connecté au projet ; l'identifiant du magasin en est extrait
(vercel_blob_rw_<storeId>_<secret>).
"""
import mimetypes
import os

import requests
from django.core.exceptions import ImproperlyConfigured
from django.core.files.base import ContentFile
from django.core.files.storage import Storage
from django.utils.deconstruct import deconstructible

API_URL = "https://vercel.com/api/blob"
API_VERSION = "13"


@deconstructible
class VercelBlobStorage(Storage):
    def __init__(self, token=None, timeout=60):
        self.token = token or os.environ.get("BLOB_READ_WRITE_TOKEN", "")
        self.timeout = timeout
        if not self.token:
            raise ImproperlyConfigured("BLOB_READ_WRITE_TOKEN est requis pour STORAGE_BACKEND=vercel_blob.")
        parts = self.token.split("_")
        self.store_id = parts[3] if len(parts) > 3 else ""
        if not self.store_id:
            raise ImproperlyConfigured("BLOB_READ_WRITE_TOKEN n'a pas le format attendu.")

    def _headers(self, extra=None):
        headers = {
            "authorization": f"Bearer {self.token}",
            "x-api-version": API_VERSION,
            "x-vercel-blob-store-id": self.store_id,
        }
        headers.update(extra or {})
        return headers

    def _save(self, name, content):
        name = name.replace("\\", "/").lstrip("/")
        content.seek(0)
        data = content.read()
        content_type = getattr(content, "content_type", None) or mimetypes.guess_type(name)[0] or "application/octet-stream"
        response = requests.put(
            f"{API_URL}/",
            params={"pathname": name},
            data=data,
            headers=self._headers({
                "x-vercel-blob-access": "public",
                "x-add-random-suffix": "1",
                "x-content-type": content_type,
                "x-content-length": str(len(data)),
            }),
            timeout=self.timeout,
        )
        response.raise_for_status()
        # Le chemin renvoyé contient le suffixe aléatoire ajouté par Vercel.
        return response.json()["pathname"]

    def url(self, name):
        return f"https://{self.store_id}.public.blob.vercel-storage.com/{name}"

    def delete(self, name):
        if not name:
            return
        response = requests.post(
            f"{API_URL}/delete",
            json={"urls": [self.url(name)]},
            headers=self._headers({"content-type": "application/json"}),
            timeout=self.timeout,
        )
        if response.status_code not in (200, 404):
            response.raise_for_status()

    def exists(self, name):
        # Chaque envoi reçoit un suffixe aléatoire : aucun conflit de nom possible.
        return False

    def _open(self, name, mode="rb"):
        response = requests.get(self.url(name), timeout=self.timeout)
        response.raise_for_status()
        return ContentFile(response.content, name=name)

    def size(self, name):
        response = requests.head(self.url(name), timeout=self.timeout)
        return int(response.headers.get("content-length", 0))
