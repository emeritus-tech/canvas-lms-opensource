# bin/sh
echo '---> Login to ECR'
aws ecr get-login-password --region ap-southeast-1 | docker login --username AWS --password-stdin xxxxxxxxx.dkr.ecr.ap-southeast-1.amazonaws.com
echo '---> Removing dangling images from server'
docker image prune -f
echo '---> Removing untagged images from ECR repo'
IMAGES_TO_DELETE=$( aws ecr list-images --region ap-southeast-1 --repository-name canvaslms-web --filter "tagStatus=UNTAGGED" --query 'imageIds[*]' --output json )
aws ecr batch-delete-image --region ap-southeast-1 --repository-name canvaslms-web --image-ids "$IMAGES_TO_DELETE" || true --profile em_ecr_user
echo '---> Deployment Completed'
