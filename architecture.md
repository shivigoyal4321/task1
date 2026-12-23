# AWS Deployment Architecture — Placement Portal

## 1. Request Flow (HTTPS)
`Student Browser` → `Route 53 (DNS)` → `Application Load Balancer (ALB, Public Subnets, Port 443)` → `ECS Fargate API Containers (Private Subnets, Port 8080)` → `RDS PostgreSQL (Private Subnets, Port 5432)`

To survive a single Availability Zone (AZ) failure, all layers are deployed across **two Availability Zones (AZ-A and AZ-B)**:
* **Public Subnets (AZ-A & AZ-B):** Application Load Balancer (ALB) and NAT Gateway. Routed to the Internet Gateway (`0.0.0.0/0 -> IGW`).
* **Private App Subnets (AZ-A & AZ-B):** ECS Fargate API tasks. Outbound traffic (e.g., pulling images, calling AWS services) routes through the NAT Gateway (`0.0.0.0/0 -> NAT`).
* **Private DB Subnets (AZ-A & AZ-B):** RDS PostgreSQL Primary in AZ-A with a synchronous Standby replica in AZ-B (Multi-AZ). No direct internet route.

## 2. Security Groups (Allowed Ports & Sources)
* **ALB Security Group:** Inbound TCP `443` (HTTPS) from `0.0.0.0/0` (public internet).
* **API Container Security Group:** Inbound TCP `8080` **only** from the ALB Security Group.
* **RDS PostgreSQL Security Group:** Inbound TCP `5432` **only** from the API Container Security Group.

## 3. Scaling Strategy (20 → 200 RPS Spike at 09:00)
* **Scheduled Pre-Scaling:** Because the 09:00 rush is predictable, ECS Scheduled Scaling increases the desired task count **5–10 minutes before 09:00** (e.g., from 2 tasks to 10–12 tasks across both AZs) so containers are warm and ready before students hit submit.
* **Reactive Auto Scaling:** Target tracking policies scale out further if average CPU > 65% or ALB request count per target spikes, and scale back down after 09:30 to save cost.

## 4. IAM (Least Privilege)
* **ECS Task Execution Role:** Used only by the AWS platform to pull Docker images from ECR and fetch the DB password from AWS Secrets Manager.
* **ECS Task Role:** Used by the running API code itself; granted only the minimal permissions needed (e.g., writing logs to CloudWatch and emitting traces to X-Ray). No admin or wildcard (`*`) permissions.

## 5. Cost Trade-Off
* **Decision:** Using **RDS PostgreSQL Multi-AZ** (primary + standby across two zones) roughly **doubles the database cost** compared to a Single-AZ instance.
* **Why it's worth it:** During the critical 30-minute daily application window, a Single-AZ outage would take the entire portal offline. Multi-AZ provides automatic failover in ~60–120 seconds, keeping the API available as required.
  
```mermaid
flowchart TB
    Student["Student Browser (HTTPS)"] -->|"Port 443"| DNS["Route 53 (DNS)"]
    DNS -->|"Port 443"| ALB

    subgraph VPC ["AWS VPC"]
        direction TB

        subgraph AZ_A ["Availability Zone A"]
            direction TB
            subgraph Pub_A ["Public Subnet (0.0.0.0/0 -> IGW)"]
                ALB["Application Load Balancer (ALB)"]
                NAT_A["NAT Gateway"]
            end
            subgraph PrivApp_A ["Private App Subnet (0.0.0.0/0 -> NAT)"]
                API_A["ECS Fargate API"]
            end
            subgraph PrivDB_A ["Private DB Subnet (No Internet)"]
                DB_Primary[("RDS PostgreSQL (Primary)")]
            end
        end

        subgraph AZ_B ["Availability Zone B"]
            direction TB
            subgraph Pub_B ["Public Subnet (0.0.0.0/0 -> IGW)"]
                NAT_B["NAT Gateway"]
            end
            subgraph PrivApp_B ["Private App Subnet (0.0.0.0/0 -> NAT)"]
                API_B["ECS Fargate API"]
            end
            subgraph PrivDB_B ["Private DB Subnet (No Internet)"]
                DB_Standby[("RDS PostgreSQL (Standby)")]
            end
        end
    end

    ALB -->|"Port 8080"| API_A
    ALB -->|"Port 8080"| API_B
    API_A -->|"Port 5432"| DB_Primary
    API_B -->|"Port 5432"| DB_Primary
    DB_Primary -.->|"Sync Replication"| DB_Standby
```
