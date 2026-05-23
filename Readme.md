# Ideas of the project

Make simple version of URL-shortner with serverless architecture based on AWS resources (during develop should be using floci and terraform).

# Resources that will be used

## Lambdas:

- `shorten-url` -> takes Url, generates unique hash-code, saves in dynamodb and returns link with this hash
- `redirect-url` -> reads from dynamodb hash and returns real link. HTTP 302. Send event to SQS to log statistics for links navigation
- `process-analytics` -> triggered by sqs - updates links counter in db

## Networking and API:

- AWS API Gateway - `shortening_api` :
  - POST `/shorten`
  - GET `/code`

## Persistance and storage:

- Dynamodb `shortening_table`:
  - PK -> `link#{hash_value}`
  - Website -> url of desired website
  - ClickCounter -> number of clicks

## Events:

- SQS `shortening_sqs`:
- EventSourceMapping `shortening_mapping`

## IAM and observability:

- Each lambdas should have own roles with minimum permissions
  - `shorten-url` -> dynamodb:PutItem and probably get to check if hash is duplicated
  - `redirect-url` -> dynamodb:GetItem, sqs:SendMessage
  - `process-analytics` -> sqs:ReceiveMessage, sqs:DeleteMessage, dynamodb:UpdateItem.
- Cloud watch logs for lambdas `shortener_log_group`
