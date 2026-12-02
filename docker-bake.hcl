variable "IMAGE_NAME" {
  default = "sinfallas/base-mobile-appium"
}

variable "NODE_VERSION" {
  default = "26"
}

variable "BUILD_DATE" {
  default = ""
}

variable "HOST_PLATFORM" {
  default = "linux/amd64"
}

variable "PLATFORMS" {
  default = "linux/arm64,linux/amd64"
}

group "default" {
  targets = ["validate"]
}

target "_common" {
  context    = "."
  dockerfile = "Dockerfile26"
  pull       = true
  args = {
    NODE_VERSION = NODE_VERSION
    BUILD_DATE   = BUILD_DATE != "" ? BUILD_DATE : timestamp()
  }
}

target "validate" {
  inherits  = ["_common"]
  platforms = [HOST_PLATFORM]
  tags      = ["${IMAGE_NAME}:validate-${NODE_VERSION}"]
  output    = ["type=docker,compression=uncompressed"]
}

target "validate-arm64" {
  inherits  = ["_common"]
  platforms = ["linux/arm64"]
  tags      = ["${IMAGE_NAME}:validate-arm64-${NODE_VERSION}"]
  output    = ["type=docker,compression=uncompressed"]
}

target "release" {
  inherits  = ["_common"]
  platforms = split(",", PLATFORMS)
  tags = [
    "${IMAGE_NAME}:${NODE_VERSION}",
    "${IMAGE_NAME}:latest",
  ]
}
