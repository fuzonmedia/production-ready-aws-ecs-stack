output "alb_dns_name" {
  value = aws_lb.main.dns_name
}

output "api_url" {
  value = "https://${var.api_subdomain}.${var.domain_name}"
}

output "frontend_url" {
  value = "https://${var.domain_name}"
}

output "rds_endpoint" {
  value = aws_db_instance.postgres.address
}

output "redis_endpoint" {
  value = aws_elasticache_cluster.redis.cache_nodes[0].address
}

output "ecr_api_repository_url" {
  value = aws_ecr_repository.api.repository_url
}

output "ecr_worker_repository_url" {
  value = aws_ecr_repository.worker.repository_url
}

output "ecr_frontend_repository_url" {
  value = aws_ecr_repository.frontend.repository_url
}

output "ecs_cluster_name" {
  value = aws_ecs_cluster.main.name
}

output "ecs_api_service_name" {
  value = aws_ecs_service.api.name
}

output "ecs_worker_service_name" {
  value = aws_ecs_service.worker.name
}

output "ecs_frontend_service_name" {
  value = aws_ecs_service.frontend.name
}

output "ecs_task_execution_role_arn" {
  value = aws_iam_role.ecs_task_execution.arn
}

output "ecs_task_role_arn" {
  value = aws_iam_role.ecs_task.arn
}

output "ecs_security_group_id" {
  value = aws_security_group.ecs.id
}

output "cloudwatch_log_group_api" {
  value = aws_cloudwatch_log_group.api.name
}

output "cloudwatch_log_group_worker" {
  value = aws_cloudwatch_log_group.worker.name
}

output "cloudwatch_log_group_frontend" {
  value = aws_cloudwatch_log_group.frontend.name
}
