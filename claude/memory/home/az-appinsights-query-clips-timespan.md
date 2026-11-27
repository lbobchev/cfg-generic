---
name: az-appinsights-query-clips-timespan
description: az monitor app-insights query silently clips results to a short default timespan; query the Log Analytics API directly instead
metadata:
  type: feedback
---

`az monitor app-insights query --analytics-query "... | where timestamp > ago(7d) ..."` clips the results to a short default timespan (a few hours) and ignores the `ago()` in the query. The result looks complete, so it looks as if the older data does not exist.

Also: a result with a datetime column from an aggregate (`max(timestamp)`, `min(timestamp)`) fails with `BadArgumentError`. `bin(timestamp, 1h)` in a `by` clause works.

**Why:** A clipped result reads as "no data". That leads to the wrong conclusion that a job never ran or that telemetry is not set up.

**How to apply:** For more than the last hour, query the Log Analytics workspace directly and put the time range in the KQL:

```bash
TOKEN=$(az account get-access-token --resource https://api.loganalytics.io --query accessToken -o tsv)
curl -sS -X POST "https://api.loganalytics.io/v1/workspaces/<customerId>/query" \
  -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"query":"AppTraces | where TimeGenerated > ago(10d) | ..."}'
```

The workspace tables are `AppTraces`, `AppRequests` and `AppExceptions`, with `TimeGenerated`, `AppRoleName` and `Message`.
