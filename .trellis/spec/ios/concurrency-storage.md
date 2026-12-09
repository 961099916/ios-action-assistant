# Concurrency & storage

- Prefer Swift Concurrency (`async/await`). Bridge HealthKit callbacks into async APIs.
- Storage default (Q3 临时默认): JSON files + Codable under app sandbox; hit logs colocated. Keep SwiftData as optional later switch — do not hard-delete the config path.
- Secrets / tokens: Keychain only; never commit provisioning private files.
