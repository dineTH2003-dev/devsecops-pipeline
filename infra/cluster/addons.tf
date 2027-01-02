data "aws_iam_policy_document" "pod_trust" {
  statement {
    actions = ["sts:AssumeRole", "sts:TagSession"]

    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [var.account_id]
    }
  }
}

resource "aws_iam_role" "network" {
  name               = "${var.name}-network"
  assume_role_policy = data.aws_iam_policy_document.pod_trust.json
}

resource "aws_iam_role_policy_attachment" "network" {
  role       = aws_iam_role.network.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
}

# A node is ready only when these run on it.
resource "aws_eks_addon" "before_nodes" {
  for_each = {
    eks-pod-identity-agent = "v1.4.1-eksbuild.3"
    kube-proxy             = "v1.37.0-eksbuild.45"
    vpc-cni                = "v1.23.4-eksbuild.3"
  }
  cluster_name  = aws_eks_cluster.this.name
  addon_name    = each.key
  addon_version = each.value

  dynamic "pod_identity_association" {
    for_each = each.key == "vpc-cni" ? [1] : []

    content {
      role_arn        = aws_iam_role.network.arn
      service_account = "aws-node"
    }
  }

  depends_on = [aws_iam_role_policy_attachment.network]
}

resource "aws_eks_addon" "coredns" {
  cluster_name  = aws_eks_cluster.this.name
  addon_name    = "coredns"
  addon_version = "v1.14.7-eksbuild.42"
  depends_on    = [aws_eks_node_group.this]
}

# policy-controller reads attestations from one ECR repository.
data "aws_ecr_repository" "service" {
  name = var.repository_name
}

data "aws_iam_policy_document" "signature_reader" {
  statement {
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"] # this action does not support a narrower resource
  }

  statement {
    actions = [
      "ecr:BatchGetImage",
      "ecr:GetDownloadUrlForLayer",
      "ecr:ListImageReferrers",
    ]
    resources = [data.aws_ecr_repository.service.arn]
  }
}

resource "aws_iam_role" "signature_reader" {
  name               = "${var.name}-signature-reader"
  assume_role_policy = data.aws_iam_policy_document.pod_trust.json
}

resource "aws_iam_role_policy" "signature_reader" {
  name   = "read-attestations"
  role   = aws_iam_role.signature_reader.id
  policy = data.aws_iam_policy_document.signature_reader.json
}

resource "aws_eks_pod_identity_association" "signature_reader" {
  cluster_name    = aws_eks_cluster.this.name
  namespace       = "cosign-system"
  service_account = "policy-controller-webhook"
  role_arn        = aws_iam_role.signature_reader.arn
}
