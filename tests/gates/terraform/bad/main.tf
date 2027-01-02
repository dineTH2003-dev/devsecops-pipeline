# Deliberately insecure sample: a security group open to the whole internet.
resource "aws_security_group" "open" {
  name        = "open"
  description = "Open to everyone"

  ingress {
    description = "SSH from anywhere"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
