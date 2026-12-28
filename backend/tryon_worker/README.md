# SmartWear try-on worker

Laptop-side Firestore job processor for FASHN VTON 1.5. Flutter does not talk to this process directly: it writes `tryon_jobs` documents and Cloudinary URLs; this worker claims pending jobs, runs the model, uploads the JPEG result, and updates the job status.

## Files

| File | Role |
|---|---|
| `tryon_worker.py` | Firestore listener, lock, inference, Cloudinary upload |
| `tryon_job_contract.py` | Job and Cloudinary URL validation |
| `test_tryon_job_contract.py` | pytest for the contract module |

## `fashn_vton` is external (not vendored)

This folder does **not** contain the FASHN model, weights, or the `fashn_vton` Python package. `tryon_worker.py` imports `from fashn_vton import TryOnPipeline`. That package lives in the separate FASHN checkout (historically `E:\fashnvton\fashn-vton-1.5`), with weights under `E:\fashnvton\weights` unless `TRYON_WEIGHTS` is set.

Run the worker from that FASHN environment, not from a venv inside SmartWear. Copy these two modules into the FASHN repo (or put this folder on `PYTHONPATH`) so `tryon_job_contract` remains importable next to `tryon_worker.py`.

Do not copy `.venv` into this repository; local virtualenvs are gitignored.

## Dependencies (FASHN env)

- `firebase-admin`
- `torch`
- `Pillow`
- `fashn_vton` (external)

Install inside the existing conda/FASHN env, for example: `pip install firebase-admin`.

## Run

1. Stop `tryon_api.py` if it is running (two model copies will not fit in VRAM).
2. Set `GOOGLE_APPLICATION_CREDENTIALS` to a service-account JSON **outside** this repo.
3. Optional: `TRYON_DEVICE`, `TRYON_MAX_SIDE`, `TRYON_WEIGHTS`, `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_TRYON_UPLOAD_PRESET`.
4. From the FASHN repo with env activated: `python tryon_worker.py` (after copying the files as above).

Cloudinary cloud name and unsigned preset defaults match the Flutter app config. Do not change those values here.

## Tests

From this directory, with `tryon_job_contract.py` on the import path:

```
pytest test_tryon_job_contract.py
```
