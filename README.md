# Fieldnote: static marketing site on EC2 with Terraform

```
app/        static site + Dockerfile + nginx.conf
terraform/  VPC, subnet, IGW, routes, security group, IAM, private S3 bucket, EC2, Elastic IP
scripts/    collect_logs.sh (archive container logs to S3)
```

How it fits together: Terraform zips `app/` and uploads it, with `collect_logs.sh`, to the private S3 bucket.
The instance's user-data installs Docker, pulls those files from S3, builds the image, runs the container on port 80
and installs an hourly cron job for the log script. Any change to the site or script replaces the instance on the next `apply`.

## Prerequisites
Docker, Terraform 1.5+, AWS CLI with credentials (`aws sts get-caller-identity` works), and the Session Manager plugin if you want a shell.

## Step 1. Test the image locally
```bash
cd app
docker build -t fieldnote-web .
docker run --rm -p 8080:8080 fieldnote-web
curl -i http://localhost:8080/healthz      # 200 ok
```

## Step 2. Create the infrastructure
```bash
cd ../terraform
terraform init
terraform plan -out tfplan
terraform apply tfplan
```
Optional: restrict access with `-var 'allowed_http_cidrs=["203.0.113.0/24"]'`. The default is open to the internet.

## Step 3. Check HTTP
Wait 2 to 3 minutes for first boot, then:
```bash
curl -i "$(terraform output -raw site_url)"
```

## Step 4. Run the log script manually
```bash
eval "$(terraform output -raw ssm_command)"      # opens a shell on the instance
sudo /opt/ops/collect_logs.sh                    # or pass another container name
sudo tail /var/log/fieldnote-logs.cron.log       # output of scheduled runs
```

## Step 5. Confirm the archive landed in S3
```bash
aws s3 ls "s3://$(terraform output -raw bucket)/logs/" --recursive
```
Each archive is `logs/YYYY/MM/DD/web-logs-<host>-<UTC timestamp>.tar.gz` holding the container log, `docker inspect` output and `docker ps` output.

## Step 6. Change the site and redeploy
Edit `app/site/*`, then `terraform apply` again. The instance is replaced; the Elastic IP and bucket stay.

## Step 7. Tear down
```bash
terraform destroy -var force_destroy=true     # force_destroy is needed if the bucket holds logs
```

## Notes
- No SSH port is open. Shell access is through SSM Session Manager.
- The bucket blocks public access, encrypts objects, requires TLS and expires logs after 90 days. Instance permissions are limited to reading `app/*` and `ops/*` and writing `logs/*`.
- Terraform state is local. For a team, add an S3 backend with locking.
- HTTP only, as requested. For HTTPS, add an ALB with an ACM certificate or Caddy on the host.
- Cost: a t3.micro, a 16 GB volume and an Elastic IP are billed while the stack exists.
