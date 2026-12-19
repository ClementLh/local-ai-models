# Local AI Models

A small, reproducible collection of local GGUF models and setup scripts for offline software development on Windows.

The initial target is a CPU-only Windows workstation with 32 GB RAM. The repository stores documentation and helper scripts; large model weights belong in GitHub Release assets, never in normal Git history.

## Models

| Model | Intended role | Quantization | Approx. size | License |
|---|---|---:|---:|---|
| [Qwen3-4B](https://huggingface.co/Qwen/Qwen3-4B-GGUF) | General-purpose assistant; explanations, refactoring and code review | Q4_K_M | ~2.5 GB | Apache 2.0 |
| [Granite 4.2 3B](https://huggingface.co/ibm-granite/granite-4.2-3b-GGUF) | Independent comparison model with coding and instruction-following capabilities | Q4_K_M | ~2.24 GB | Apache 2.0 |

**Important:** Qwen3-4B is the first model distributed through this repository's Releases. Granite 4.2 3B is the second evaluation candidate; its official GGUF download is linked above, but it is not mirrored in this repository yet. Download it on a machine that can access Hugging Face, then use the same split/transfer/reassembly workflow below if you need to move it to an offline workstation. Do not assume the model files are present in a Release unless the Release page lists them.

Model size figures are approximate and can vary slightly by file revision. Check the upstream model card and license before using a model in a company environment. The model license does not replace your employer's software, data-handling or AI policies.

## Repository layout

```text
.
├── README.md
├── scripts/
│   ├── split_model.py
│   └── join_model.py
└── configs/
    └── llama-server.ps1
```

## 1. Download and transfer model files

On a machine with access to the model host:

1. Download the exact GGUF quantization listed in the model card.
2. Keep the upstream model card and license information with your records.
3. Split files that exceed your transfer platform's per-file limit:

```powershell
python scripts/split_model.py "C:\path\to\model.gguf" --chunk-size 1800000000
```

4. Upload the generated `.part-001`, `.part-002`, etc. and the generated `SHA256.txt` as assets to a GitHub Release. Do not commit GGUF files into the repository.
5. On the offline workstation, download all parts and `SHA256.txt` from the same Release.

The SHA-256 file is generated from the original full model before splitting. It detects corruption or incomplete transfer; it does not independently prove that the original download was authentic. For stronger provenance, compare against a checksum published by the upstream model publisher when one is available.

## 2. Reassemble and verify

Install Python 3 (the scripts use only the standard library), then run from the repository root:

```powershell
python scripts/join_model.py "C:\IA\Modele" "Qwen3-4B-Q4_K_M.gguf"
```

The script concatenates the matching part files in order, writes the output model, and verifies its SHA-256 against `SHA256.txt`. It refuses to overwrite an existing output file.

For Granite, replace the filename with the exact GGUF filename you downloaded and split. Keep each model in its own folder so part files and checksums cannot be mixed.

## 3. Run with llama.cpp

Download a Windows x64 CPU build of llama.cpp from its official GitHub Releases:
https://github.com/ggml-org/llama.cpp/releases

Extract it, for example, to `C:\IA\llama.cpp\`. Place the verified GGUF at `C:\IA\Modele\`.

From PowerShell:

```powershell
.\configs\llama-server.ps1 -ModelPath "C:\IA\Modele\Qwen3-4B-Q4_K_M.gguf"
```

The server listens only on loopback (`127.0.0.1`) at port `9931`. Its OpenAI-compatible API base URL is:

```text
http://127.0.0.1:9931/v1
```

Health check:

```powershell
Invoke-WebRequest http://127.0.0.1:9931/health
```

Stop the server with `Ctrl+C`. The `-ngl 0` setting forces CPU inference; no dedicated GPU is required. Start with an 8K context and adjust only after measuring memory use and responsiveness.

## 4. Compare the models fairly

Use the same prompt, source file, context length, temperature and output limit for both models. Test at least:

- Explain a Java/Spring class and identify concrete risks.
- Refactor one method without changing its public behavior.
- Add focused JUnit tests for an existing method.
- Review an Angular component and suggest a minimal correction.
- Follow a strict instruction to return only a unified diff.

Score each answer for correctness, whether it invents APIs, completeness, instruction-following, speed and memory use. Run the proposed code through your actual build and tests. Do not judge a model from one prompt.

## 5. Safe usage

- Keep proprietary source code, credentials, tokens and customer data out of prompts unless your organization explicitly authorizes this use.
- A local server is not automatically approved for professional use. Confirm your IT/security policy before running downloaded executables or model weights.
- Bind to `127.0.0.1`; do not expose the inference server to the company network.
- Treat generated code as untrusted until reviewed, compiled and tested.
- This setup is intended for file-by-file assistance, not autonomous repository-wide changes.

## References

- [Qwen3-4B GGUF model card](https://huggingface.co/Qwen/Qwen3-4B-GGUF)
- [Qwen3 license](https://github.com/QwenLM/Qwen3)
- [IBM Granite 4.2 3B GGUF model card](https://huggingface.co/ibm-granite/granite-4.2-3b-GGUF)
- [IBM Granite 4.2 3B model card](https://huggingface.co/ibm-granite/granite-4.2-3b)
- [llama.cpp releases](https://github.com/ggml-org/llama.cpp/releases)
