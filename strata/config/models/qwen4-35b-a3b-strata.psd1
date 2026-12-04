@{
    SchemaVersion = 2
    Id = 'qwen4-35b-a3b-strata'
    DisplayName = 'Qwen4 35B A3B UD-Q4_K_XL (Unsloth GGUF on Strata)'
    # The weights of the former llama.cpp model qwen4-35b-a3b (removed 2026-12-04), at the revision Strata 0.2.26 pins
    # (GGUF_REVISION in strata_control/qwen4_family.py), plus the BF16 projector its picture reader takes.
    RelativeDirectory = '..\models\qwen4-35b-a3b'
    DeferredInference = $false
    Artifacts = @(
        @{
            File = 'Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf'
            RemoteFile = 'UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf'
            Size = 24719106144
            Sha256 = 'c70ce391c1a6bb464837e52c5c5648292cb48b7ab38fb01b2238ed0676b97cb8'
            Repository = 'unsloth/Qwen4-35B-A3B-GGUF'
            Revision = '85a51187d937d87d799be9a10fa30732ee31432c'
        }
        @{
            # Holds the PLE / n-gram table (per_layer_token_embd); the engine reads it with --ple-gguf.
            File = 'Qwen4-35B-A3B-UD-Q4_K_XL-00002-of-00002.gguf'
            RemoteFile = 'UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00002-of-00002.gguf'
            Size = 11520258240
            Sha256 = '419b93856e79a6f2338160d98d3b6b75042c57786af92c3010405b7b808dc4b4'
            Repository = 'unsloth/Qwen4-35B-A3B-GGUF'
            Revision = '85a51187d937d87d799be9a10fa30732ee31432c'
        }
        @{
            # Strata's picture reader (strata-vision) takes this BF16 file; the vision profiles of both Qwen4 models use it.
            File = 'mmproj-BF16.gguf'
            RemoteFile = 'mmproj-BF16.gguf'
            Size = 902822144
            Sha256 = 'db3ccef727493272bd338ca87a3e186caaf5fe442118de1c561f7e07ac15a70e'
            Repository = 'unsloth/Qwen4-35B-A3B-GGUF'
            Revision = '85a51187d937d87d799be9a10fa30732ee31432c'
        }
    )
}
