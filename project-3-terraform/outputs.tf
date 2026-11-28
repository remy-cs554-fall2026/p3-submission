output "api_url" {
  description = "Loopback URL for the HTTP API on the Docker host."
  value       = "http://127.0.0.1:${var.host_port}"
}

output "api_container_name" {
  description = "Name of the managed HTTP API container."
  value       = docker_container.api.name
}

output "redis_container_name" {
  description = "Name and private DNS hostname of the Redis container."
  value       = module.redis.container_name
}

output "network_name" {
  description = "Name of the dedicated network shared by the API and Redis."
  value       = docker_network.private.name
}

output "redis_volume_name" {
  description = "Name of the Docker volume mounted at /data in Redis."
  value       = module.redis.volume_name
}
