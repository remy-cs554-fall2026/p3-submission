variable "name" {
  description = "Unique name of the Redis container and prefix of the data volume."
  type        = string
  nullable    = false
}

variable "network_name" {
  description = "Existing user-defined Docker network to join."
  type        = string
  nullable    = false
}

variable "image" {
  description = "Redis image with an explicit tag or digest."
  type        = string
  default     = "redis:7-alpine"
  nullable    = false

  validation {
    condition     = can(regex(":[^/:@]+$", var.image)) && !endswith(lower(var.image), ":latest")
    error_message = "image must include an explicit tag other than latest or an image digest."
  }
}
