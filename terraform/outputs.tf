output "site_url" {
  value = "http://${aws_eip.web.public_ip}"
}
output "bucket" {
  value = aws_s3_bucket.ops.id
}
output "instance_id" {
  value = aws_instance.web.id
}
output "ssm_command" {
  value = "aws ssm start-session --target ${aws_instance.web.id} --region ${var.region}"
}
