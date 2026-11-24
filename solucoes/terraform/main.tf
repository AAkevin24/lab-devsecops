# Versão corrigida. Comentários "checkov:skip" documentam exceções CONSCIENTES,
# com justificativa: é assim que se trata achado aceito, em vez de desligar a ferramenta.

resource "aws_kms_key" "artefatos" {
  #checkov:skip=CKV2_AWS_64:Policy padrao da conta no lab; em producao definir key policy explicita
  description             = "Chave para criptografia do bucket de artefatos"
  enable_key_rotation     = true
  deletion_window_in_days = 7
}

resource "aws_s3_bucket" "artefatos" {
  #checkov:skip=CKV_AWS_144:Replicação entre regiões fora do escopo do lab
  #checkov:skip=CKV_AWS_18:Access logging fora do escopo do lab
  #checkov:skip=CKV2_AWS_62:Notificações de evento fora do escopo do lab
  #checkov:skip=CKV2_AWS_61:Lifecycle fora do escopo do lab
  bucket = "${var.project}-artefatos"
}

resource "aws_s3_bucket_public_access_block" "artefatos" {
  bucket                  = aws_s3_bucket.artefatos.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "artefatos" {
  bucket = aws_s3_bucket.artefatos.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "artefatos" {
  bucket = aws_s3_bucket.artefatos.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.artefatos.arn
    }
    bucket_key_enabled = true
  }
}

resource "aws_security_group" "app" {
  #checkov:skip=CKV2_AWS_5:SG de exemplo, não anexado a recurso no lab
  name        = "${var.project}-app"
  description = "SG da aplicacao"

  ingress {
    description = "HTTPS apenas da rede interna"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  egress {
    description = "HTTPS de saida"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Least privilege: só o necessário para publicar imagens no ECR do projeto
resource "aws_iam_policy" "deploy" {
  name = "${var.project}-deploy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "EcrAuth"
        Effect   = "Allow"
        Action   = ["ecr:GetAuthorizationToken"]
        Resource = "*" # esta ação não aceita restrição por recurso
      },
      {
        Sid    = "EcrPush"
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:PutImage",
          "ecr:BatchGetImage"
        ]
        Resource = aws_ecr_repository.app.arn
      }
    ]
  })
}

resource "aws_ecr_repository" "app" {
  name                 = "${var.project}-app"
  image_tag_mutability = "IMMUTABLE" # uma tag nunca é sobrescrita

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "KMS"
    kms_key         = aws_kms_key.artefatos.arn
  }
}
