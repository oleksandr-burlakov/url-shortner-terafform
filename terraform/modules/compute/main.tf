resource "aws_iam_role" "lambda_role" {
  name = "${var.project_name}-lambda-role-${var.environment}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}

resource "aws_iam_policy" "lambda_policy" {
  name = "${var.project_name}-lambda-policy-${var.environment}"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["dynamodb:PutItem", "dynamodb:GetItem", "dynamodb:UpdateItem"]
        Resource = var.dynamodb_table_arn
      },
      {
        Effect   = "Allow"
        Action   = ["sqs:SendMessage", "sqs:ReceiveMessage", "sqs:DeleteMessage", "sqs:GetQueueAttributes"]
        Resource = var.sqs_queue_arn
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_attach" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = aws_iam_policy.lambda_policy.arn
}

data "archive_file" "shorten_zip" {
  type        = "zip"
  source_dir  = "${path.root}/../../../apps/functions/shorten"
  output_path = "${path.module}/files/shorten.zip"
}

data "archive_file" "redirect_zip" {
  type        = "zip"
  source_dir  = "${path.root}/../../../apps/functions/redirect"
  output_path = "${path.module}/files/redirect.zip"
}

data "archive_file" "analytics_zip" {
  type        = "zip"
  source_dir  = "${path.root}/../../../apps/functions/analytics"
  output_path = "${path.module}/files/analytics.zip"
}

resource "aws_lambda_function" "shorten" {
  filename         = data.archive_file.shorten_zip.output_path
  function_name    = "${var.project_name}-shorten-${var.environment}"
  role             = aws_iam_role.lambda_role.arn
  handler          = "index.handler"
  runtime          = "python3.13"
  source_code_hash = data.archive_file.shorten_zip.output_base64sha256
  environment { variables = { TABLE_NAME = var.dynamodb_table_name } }
}

resource "aws_lambda_function" "redirect" {
  filename         = data.archive_file.redirect_zip.output_path
  function_name    = "${var.project_name}-redirect-${var.environment}"
  role             = aws_iam_role.lambda_role.arn
  handler          = "index.handler"
  runtime          = "nodejs18.x"
  source_code_hash = data.archive_file.redirect_zip.output_base64sha256
  environment {
    variables = {
      TABLE_NAME = var.dynamodb_table_name
      QUEUE_URL  = var.sqs_queue_url
    }
  }
}

resource "aws_lambda_function" "analytics" {
  filename         = data.archive_file.analytics_zip.output_path
  function_name    = "${var.project_name}-analytics-${var.environment}"
  role             = aws_iam_role.lambda_role.arn
  handler          = "index.handler"
  runtime          = "nodejs18.x"
  source_code_hash = data.archive_file.analytics_zip.output_base64sha256
  environment { variables = { TABLE_NAME = var.dynamodb_table_name } }
}

resource "aws_lambda_event_source_mapping" "sqs_trigger" {
  event_source_arn = var.sqs_queue_arn
  function_name    = aws_lambda_function.analytics.arn
  batch_size       = 10
}