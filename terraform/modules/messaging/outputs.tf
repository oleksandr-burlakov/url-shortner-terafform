output "queue_arn" { value = aws_sqs_queue.analytics_queue.arn }
output "queue_url" { value = aws_sqs_queue.analytics_queue.id }