locals {
  name_prefix = "cs554-p3-${var.environment}"
}

resource "docker_network" "private" {
  name   = "${local.name_prefix}-net"
  driver = "bridge"
}

module "redis" {
  source = "./modules/redis"

  # Keep targeted Redis image operations subject to the workspace check.
  depends_on = [docker_network.private]

  name         = "${local.name_prefix}-redis"
  network_name = docker_network.private.name
}

resource "docker_container" "api" {
  name     = "${local.name_prefix}-api"
  image    = var.api_image
  must_run = true
  restart  = "no"

  env = [
    "REDIS_HOST=${module.redis.container_name}",
    "REDIS_PORT=6379",
    "SERVICE_NAME=${local.name_prefix}-api",
  ]

  networks_advanced {
    name = docker_network.private.name
  }

  ports {
    internal = 3000
    external = var.host_port
    ip       = "127.0.0.1"
    protocol = "tcp"
  }
}
