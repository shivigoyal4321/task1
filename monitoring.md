# Monitoring Plan — Placement Portal API

## 1. Service Level Targets & Alerts

| Target | Metric (CloudWatch / ALB) | Threshold | Evaluation Window | First Actions (On-Call) |
| :--- | :--- | :--- | :--- | :--- |
| **p95 Latency < 800 ms** | `TargetResponseTime` (p95) | `> 800 ms` | 5 minutes (2 consecutive 5-min periods) | 1. Check ECS/container CPU & memory utilization and auto-scaling status.<br>2. Check RDS PostgreSQL CPU, free memory, and active connections.<br>3. Look for slow database queries or lock waits. |
| **5xx Error Rate < 1%** | `(HTTPCode_Target_5XX_Count / RequestCount) * 100` | `> 1%` | 5 minutes (2 consecutive 5-min periods) | 1. Check recent deployments—if one just went live, initiate rollback.<br>2. Inspect API container logs for uncaught exceptions or DB timeouts.<br>3. Verify health of both Availability Zones and RDS Multi-AZ failover status. |

*Note: During the daily 09:00–09:30 application spike, alert notifications go directly to the on-call engineer via Slack/PagerDuty (SNS) so issues are caught before students time out.*

## 2. Following One Request Without Exposing Student Data

To debug a slow or failed submission without logging sensitive information (such as student names, emails, phone numbers, or resumes):

1. **Generate a Correlation ID:** When a request hits the Load Balancer or API gateway, assign a unique, random `request_id` (UUID) or W3C `trace_id` (e.g., via AWS X-Ray / OpenTelemetry).
2. **Propagate the ID:** Pass `X-Request-ID` in the request headers and include it in every structured JSON log line emitted by the API and database query wrapper.
3. **Strip PII from Logs:** Configure the logger to record only non-sensitive metadata:
   * `request_id` / `trace_id`
   * `timestamp`
   * `http_method` and `route` (e.g., `POST /applications`)
   * `status_code` (e.g., `201`, `409`, `500`)
   * `latency_ms`
   * `error_code` (if failed)
   * *Excluded:* student name, email, phone number, auth tokens, and full request bodies.
4. **Trace End-to-End:** If a student reports a failed submission, the team searches logs and traces by the `request_id` (or timestamp + route + status) to see the exact step—API handler, database call, or network timeout—where the failure or delay happened.
