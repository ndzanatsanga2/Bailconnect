from django.core.files.base import ContentFile

from config.vercel_blob import VercelBlobStorage


class FakeResponse:
    def __init__(self, data=None, status_code=200):
        self._data = data or {}
        self.status_code = status_code

    def json(self):
        return self._data

    def raise_for_status(self):
        if self.status_code >= 400:
            raise RuntimeError(self.status_code)


def test_envoi_et_suppression(monkeypatch):
    appels = []

    def fake_put(url, params, data, headers, timeout):
        appels.append(("put", url, params, headers))
        return FakeResponse({"pathname": "listings/photo-AbC123.jpg"})

    def fake_post(url, json, headers, timeout):
        appels.append(("post", url, json, headers))
        return FakeResponse()

    monkeypatch.setattr("config.vercel_blob.requests.put", fake_put)
    monkeypatch.setattr("config.vercel_blob.requests.post", fake_post)
    storage = VercelBlobStorage(token="vercel_blob_rw_STORE42_secret")

    nom = storage.save("listings/photo.jpg", ContentFile(b"image", name="photo.jpg"))
    assert nom == "listings/photo-AbC123.jpg"
    assert storage.url(nom) == "https://STORE42.public.blob.vercel-storage.com/listings/photo-AbC123.jpg"
    _, url, params, headers = appels[0]
    assert url == "https://vercel.com/api/blob/"
    assert params == {"pathname": "listings/photo.jpg"}
    assert headers["authorization"] == "Bearer vercel_blob_rw_STORE42_secret"
    assert headers["x-vercel-blob-store-id"] == "STORE42"
    assert headers["x-vercel-blob-access"] == "public"
    assert headers["x-content-type"] == "image/jpeg"

    storage.delete(nom)
    assert appels[1][1] == "https://vercel.com/api/blob/delete"
    assert appels[1][2] == {"urls": [storage.url(nom)]}
