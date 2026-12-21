# License and provenance notice for rawan_facenet.tflite

## Status

The license and original source of `rawan_facenet.tflite` could not be verified from the file or its embedded metadata. The file contains TensorFlow Lite conversion metadata and runtime-version metadata, but no embedded license, model card, author, or source URI.

Do not redistribute or deploy this model in production until written authorization or a license from the model provider is obtained.

## File integrity

- SHA-256: `8860D9AA9CBD35C37C92A5968DB0C9C2CDE758B18A3A522F1D6A89F9F8390067`

## Integration assumptions

- Input: float32 tensor shaped `[1, 160, 160, 3]`
- Output: float32 embedding shaped `[1, 512]`
- Pixel preprocessing: RGB, `(pixel - 127.5) / 127.5`
- Face preprocessing: crop to the detected face with 18% padding, resize to `160x160`, preserve RGB channel order
- Output: L2-normalized before cosine similarity

These preprocessing assumptions need model-specific validation with a trusted positive/negative face dataset before production use.
