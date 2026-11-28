terraform {
  required_providers {
    docker = {
      source = "kreuzwerker/docker"
    }
  }
}

resource "docker_image" "redis" {
  name         = var.image
  keep_locally = true
}

resource "docker_volume" "data" {
  name = "${var.name}-data"
}

resource "docker_container" "redis" {
  name    = var.name
  image   = docker_image.redis.image_id
  command = ["redis-server", "--appendonly", "yes", "--appendfsync", "everysec"]

  networks_advanced {
    name = var.network_name
  }

  volumes {
    volume_name    = docker_volume.data.name
    container_path = "/data"
  }

  healthcheck {
    test         = ["CMD", "redis-cli", "ping"]
    interval     = "2s"
    timeout      = "1s"
    retries      = 10
    start_period = "2s"
  }

  wait         = true
  wait_timeout = 30
}
