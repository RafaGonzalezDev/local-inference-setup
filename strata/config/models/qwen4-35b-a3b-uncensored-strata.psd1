@{
    SchemaVersion = 2
    Id = 'qwen4-35b-a3b-uncensored-strata'
    DisplayName = 'Qwen4 35B A3B Uncensored Q4_K_M (AtomicChat GGUF on Strata, manual recipe)'
    # The file of the former llama.cpp model qwen4-35b-a3b-uncensored (removed 2026-12-04). One GGUF that also holds the PLE table and the
    # MTP block. Its vision profiles read mmproj-BF16.gguf from qwen4-35b-a3b-strata: the tensors of this publication's
    # F16 projector match Unsloth's F16 byte for byte (checked 2026-12-04).
    RelativeDirectory = '..\models\qwen4-35b-a3b-uncensored'
    DeferredInference = $false
    Artifacts = @(
        @{
            File = 'Qwen4-35B-A3B-Uncensored-AD-Q4_K_M.gguf'
            RemoteFile = 'Qwen4-35B-A3B-Uncensored-AD-Q4_K_M.gguf'
            Size = 38576714016
            Sha256 = 'a66521e2dc9cc02d31932a0b73144990fffbf4fd7f2d45a429086aa49a84dcb5'
            Repository = 'AtomicChat/Qwen4-35B-A3B-Uncensored-GGUF'
            Revision = 'cce70fd80f96eb3a075aac42c2774dedfa3434c6'
        }
    )
}
