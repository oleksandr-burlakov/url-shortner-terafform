resource "aws_sqs_queue" "analytics_queue" {
  name = "${var.project_name}-analytics-queue-${var.environment}"
  
  visibility_timeout_seconds = 30
  
  message_retention_seconds = 345600

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.analytics_dlq.arn
    maxReceiveCount     = 3
  })
}

resource "aws_sqs_queue" "analytics_dlq" {
  name = "${var.project_name}-analytics-dlq-${var.environment}"
}