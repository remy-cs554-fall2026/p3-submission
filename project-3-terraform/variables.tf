variable "host_port" {
  description = "Free, unprivileged loopback TCP port for the HTTP API."
  type        = number
  default     = 18080
  nullable    = false

  validation {
    condition     = var.host_port >= 1024 && var.host_port <= 65535 && var.host_port == floor(var.host_port)
    error_message = "host_port must be an integer from 1024 to 65535."
  }
}

variable "environment" {
  description = "Short lowercase environment label used to name Docker resources."
  type        = string
  default     = "dev"
  nullable    = false

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,19}$", var.environment))
    error_message = "environment must start with a lowercase letter and contain at most 20 lowercase letters, digits, or hyphens."
  }

  validation {
    condition     = var.environment != "default" && var.environment == terraform.workspace
    error_message = "Select a named Terraform workspace that matches environment before running plan, apply, or destroy. The default workspace is reserved."
  }
}

variable "api_image" {
  description = "Tagged or digest-pinned instructor API image to use. Build the default image locally before applying."
  type        = string
  default     = "cs454-project3-api:1.0"
  nullable    = false

  validation {
    condition     = can(regex(":[^/:@]+$", var.api_image)) && !endswith(lower(var.api_image), ":latest")
    error_message = "api_image must include an explicit tag other than latest or an image digest."
  }
}
