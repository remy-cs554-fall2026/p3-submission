output "container_name" {
  description = "Redis container name and DNS hostname on the Docker network."
  value       = docker_container.redis.name
}

output "volume_name" {
  description = "Name of the Docker volume mounted at /data."
  value       = docker_volume.data.name
}
