variable "region" {
  type    = string
  default = "us-east-1"
}
variable "project" {
  type    = string
  default = "fieldnote"
}
variable "vpc_cidr" {
  type    = string
  default = "10.20.0.0/16"
}
variable "public_subnet_cidr" {
  type    = string
  default = "10.20.1.0/24"
}
variable "instance_type" {
  type    = string
  default = "t3.micro"
}
variable "allowed_http_cidrs" {
  description = "Who may reach the site on port 80"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}
variable "log_retention_days" {
  type    = number
  default = 90
}
variable "force_destroy" {
  description = "Let 'terraform destroy' delete the bucket even if it holds logs"
  type        = bool
  default     = false
}
