variable "name" {

  description = "Project name"

  type = string

}

variable "environment" {

  description = "Deployment environment"

  type = string

}

variable "common_tags" {

  type = map(string)

  default = {}

}