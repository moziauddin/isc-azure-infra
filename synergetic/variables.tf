variable "location" {
  description = "Azure region for all resources"
  type        = string
  default     = "australiacentral"
}

variable "environment" {
  description = "Environment tag (e.g. dev, staging, prod)"
  type        = string
}

variable "resource_group_name" {
  description = "Name of the main resource group"
  type        = string
}

variable "vnet_address_space" {
  description = "Address space for the virtual network"
  type        = string
}

variable "subnet_address_prefix" {
  description = "Address prefix for the main subnet"
  type        = string
}

variable "private_ip_webserver" {
  description = "Private ip for the webserver"
  type = string
}

variable "private_ip_appserver" {
  description = "Private ip for the sql and application server"
  type = string
}

variable "admin_username" {
  description = "Admin username for VMs"
  type        = string
}

variable "admin_password" {
  type        = string
  sensitive   = true
}