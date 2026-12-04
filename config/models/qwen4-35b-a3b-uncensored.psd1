@{
    SchemaVersion = 2
    Id = 'qwen4-35b-a3b-uncensored'
    DisplayName = 'Qwen4 35B A3B Uncensored'
    RelativeDirectory = 'models\qwen4-35b-a3b-uncensored'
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
        @{
            File = 'mmproj-Qwen4-35B-A3B-F16.gguf'
            RemoteFile = 'mmproj-Qwen4-35B-A3B-F16.gguf'
            Size = 899283104
            Sha256 = '2cbab98319622627295d8bc182e79e504e5417c868633119fe1c0037561f1855'
            Repository = 'AtomicChat/Qwen4-35B-A3B-Uncensored-GGUF'
            Revision = 'cce70fd80f96eb3a075aac42c2774dedfa3434c6'
        }
    )
}
