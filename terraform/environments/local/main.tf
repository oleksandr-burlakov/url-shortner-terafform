terraform {
  required_version = ">= 1.0.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region     = var.aws_region
  access_key = "mock_key"
  secret_key = "mock_secret"

  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true

  ignore_tags {
    key_prefixes = ["*"]
  }

  endpoints {
    apigatewayv2 = "http://localhost:4566"
    lambda       = "http://localhost:4566"
    dynamodb     = "http://localhost:4566"
    sqs          = "http://localhost:4566"
    iam          = "http://localhost:4566"
    cloudwatch   = "http://localhost:4566"
  }
  
  default_tags {
    tags = {
      Environment = var.environment
      Project     = var.project_name
    }
  }
}

module "database" {
  source = "../../modules/database"
  environment = var.environment
  project_name = var.project_name
}

module "messaging" {
  source = "../../modules/messaging"
  environment = var.environment
  project_name = var.project_name
}

module "compute" {
  source = "../../modules/compute"
  environment = var.environment
  project_name = var.project_name
  dynamodb_table_arn = module.database.table_arn
  dynamodb_table_name = module.database.table_name
  sqs_queue_arn = module.messaging.queue_arn
  sqs_queue_url = module.messaging.queue_url
}

module "gateway" {
  source = "../../modules/gateway"
  environment = var.environment
  project_name = var.project_name
  shorten_invoke_arn = module.compute.shorten_invoke_arn
  redirect_invoke_arn = module.compute.redirect_invoke_arn
  shorten_lambda_name = module.compute.shorten_name
  redirect_lambda_name = module.compute.redirect_name
}

output "base_url" {
  value = module.gateway.api_endpoint
  description = "Base URL for the API Gateway"
}