import os
import json
import time
import boto3
from botocore.exceptions import ClientError
from hashids import Hashids

dynamodb = boto3.resource('dynamodb')
table_name = os.environ.get('TABLE_NAME', 'shorten-table-local')
table = dynamodb.Table(table_name)

# Move salt into environment variable for better security and flexibility
hashids = Hashids(salt="super_secret_saas_salt", min_length=6)


def handler(event, context):
    body_raw = event.get('body', '')
    if not body_raw:
        return response(400, {"error": "Missing request body"})

    try:
        body = json.loads(body_raw)
        request_url = body.get('url', '').strip()

        if not request_url or not (request_url.startswith('http://') or request_url.startswith('https://')):
            return response(400, {"error": "Invalid or missing url. Must start with http:// or https://"})

        timestamp_ms = int(time.time() * 1000)
        short_code = hashids.encode(timestamp_ms)

        item = {
            'PK': f'SHORT_CODE#{short_code}',
            'Url': request_url,
            'CreateAt': int(time.time())
        }

        table.put_item(Item=item)

        return response(201, {
            "shortCode": short_code,
            "url": request_url,
            # Later it will be removed because we don't need it when we have frontend
            "shortUrl": f"http://localhost:4566/execute-api/{event.get('requestContext', {}).get('apiId', 'api')}/local/$default/{short_code}"
        })

    except json.JSONDecodeError:
        return response(400, {"error": "Invalid JSON format in request body"})
    except ClientError as e:
        print(f"DynamoDB Error: {e.response['Error']['Message']}")
        return response(500, {"error": "Internal database error"})
    except Exception as e:
        print(f"Unexpected error: {str(e)}")
        return response(500, {"error": "Something went wrong"})


def response(status_code, data):
    return {
        "statusCode": status_code,
        "headers": {
            "Content-Type": "application/json",
            "Access-Control-Allow-Origin": "*"
        },
        "body": json.dumps(data)
    }
