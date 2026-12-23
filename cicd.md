# CI/CD Pipeline Flow — Placement Portal

All steps involving live AWS credentials, ECR pushes, ECS updates, and health checks are **pseudocode / untested** for this design task.

```mermaid
flowchart LR
    A["Git Commit\n(push to main)"] --> B["Run Tests\n(untested)"]
    B --> C["Build & Push\nDocker Image\n(untested)"]
    C --> D["Deploy to Staging\n+ Smoke Test\n(untested)"]
    D --> E["Deploy to Production\n(save previous good image)\n(untested)"]
    E --> F{"Production\nHealth Check\nOK?"}

    F -->|"Yes (Success Path)"| G["Release Complete\nServing Live Traffic"]
    F -->|"No (Rollback Path)"| H["Rollback to Previous\nKnown-Good Image\n(pseudocode)"]
    H --> I["Alert On-Call\nEngineer (SNS/Slack)"]

    style G fill:#d4edda,stroke:#28a745,stroke-width:2px
    style H fill:#f8d7da,stroke:#dc3545,stroke-width:2px
    style I fill:#f8d7da,stroke:#dc3545,stroke-width:2px
```

* **Green box (Success Path):** Commit passes tests, builds a container image, verifies in Staging, deploys to Production, and passes `/health`.
* **Red boxes (Rollback Path):** If the Production health check fails, the pipeline automatically reverts ECS back to the last known-good task definition/image and alerts the on-call engineer.
