import { APIGatewayProxyEventV2, APIGatewayProxyResultV2 } from "aws-lambda";
import { DynamoDBClient } from "@aws-sdk/client-dynamodb";
import { DynamoDBDocumentClient, GetCommand } from "@aws-sdk/lib-dynamodb";

const client = new DynamoDBClient({});
const docClient = DynamoDBDocumentClient.from(client);
const tableName = process.env.TABLE_NAME || "short-table-local";

export const handler = async (
  event: APIGatewayProxyEventV2,
): Promise<APIGatewayProxyResultV2> => {
  try {
    let shortCode = event.pathParameters?.shortCode;

    if (!shortCode && event.rawPath) {
      shortCode = event.rawPath.split("/").filter(Boolean)[0];
    }

    if (!shortCode) {
      return {
        statusCode: 400,
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          error: "Missing short code in path",
          event: event,
        }),
      };
    }

    const command = new GetCommand({
      TableName: tableName,
      Key: {
        PK: `SHORT_CODE#${shortCode}`,
      },
    });

    const response = await docClient.send(command);

    if (!response.Item) {
      return {
        statusCode: 404,
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ error: "Short URL not found or expired" }),
      };
    }

    const longUrl = response.Item.Url;

    return {
      statusCode: 302,
      headers: {
        Location: longUrl,
        "Cache-Control": "no-cache",
      },
    };
  } catch (error) {
    console.error("Error execution:", error);
    return {
      statusCode: 500,
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ error: "Internal server error" }),
    };
  }
};
