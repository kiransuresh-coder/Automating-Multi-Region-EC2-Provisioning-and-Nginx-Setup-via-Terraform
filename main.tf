provider "aws" {
  alias  = "us_west_1"
  region = "us-west-1"
}

provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"
}

# Dynamic AMI lookup
data "aws_ami" "amazon_linux_west" {
  provider    = aws.us_west_1
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }
}

data "aws_ami" "amazon_linux_east" {
  provider    = aws.us_east_1
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }
}

# VPCs
resource "aws_vpc" "example" {
  provider   = aws.us_west_1
  cidr_block = "10.0.0.0/16"
  tags = {
    Name = "example-vpc"
  }
}

resource "aws_vpc" "example_east" {
  provider   = aws.us_east_1
  cidr_block = "10.1.0.0/16"
  tags = {
    Name = "example-vpc-east"
  }
}

# Subnets
resource "aws_subnet" "example" {
  provider          = aws.us_west_1
  vpc_id            = aws_vpc.example.id
  cidr_block        = "10.0.1.0/24"
  availability_zone = "us-west-1a"
  tags = {
    Name = "example-subnet"
  }
}

resource "aws_subnet" "example_east" {
  provider          = aws.us_east_1
  vpc_id            = aws_vpc.example_east.id
  cidr_block        = "10.1.1.0/24"
  availability_zone = "us-east-1a"
  tags = {
    Name = "example-subnet-east"
  }
}

# Internet Gateways
resource "aws_internet_gateway" "example" {
  provider = aws.us_west_1
  vpc_id   = aws_vpc.example.id
  tags = {
    Name = "example-igw"
  }
}

resource "aws_internet_gateway" "example_east" {
  provider = aws.us_east_1
  vpc_id   = aws_vpc.example_east.id
  tags = {
    Name = "example-igw-east"
  }
}

# Route Tables
resource "aws_route_table" "example" {
  provider = aws.us_west_1
  vpc_id   = aws_vpc.example.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.example.id
  }

  tags = {
    Name = "example-route-table"
  }
}

resource "aws_route_table" "example_east" {
  provider = aws.us_east_1
  vpc_id   = aws_vpc.example_east.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.example_east.id
  }

  tags = {
    Name = "example-route-table-east"
  }
}

# Route Table Associations
resource "aws_route_table_association" "example" {
  provider       = aws.us_west_1
  subnet_id      = aws_subnet.example.id
  route_table_id = aws_route_table.example.id
}

resource "aws_route_table_association" "example_east" {
  provider       = aws.us_east_1
  subnet_id      = aws_subnet.example_east.id
  route_table_id = aws_route_table.example_east.id
}

# Security Groups
resource "aws_security_group" "example" {
  provider    = aws.us_west_1
  name        = "example-sg"
  description = "Example security group"
  vpc_id      = aws_vpc.example.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "example_east" {
  provider    = aws.us_east_1
  name        = "example-sg-east"
  description = "Example security group east"
  vpc_id      = aws_vpc.example_east.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# SSH Key Paths
variable "private_key_path" {
  description = "Path to east-1.pem"
  default     = "D:/guvi/terraform task-2/.ssh/tf-key.pem"
}

variable "private_key_path1" {
  description = "Path to west-1.pem"
  default     = "D:/guvi/terraform task-2/.ssh/tf-key2.pem"
}

# EC2 Instances
resource "aws_instance" "example" {
  provider                  = aws.us_west_1
  ami                       = data.aws_ami.amazon_linux_west.id
  instance_type             = "t3.micro"
  subnet_id                 = aws_subnet.example.id
  vpc_security_group_ids    = [aws_security_group.example.id]
  associate_public_ip_address = true
  key_name                  = "tf-key2"

  tags = {
    Name = "ExampleInstanceWest"
  }

  provisioner "remote-exec" {
    inline = [
    "sudo amazon-linux-extras enable nginx1",
    "sudo yum clean metadata",
    "sudo yum install -y nginx",
    "sudo systemctl start nginx",
    "sudo systemctl enable nginx",
    "echo '<h1>Hello from Terraform ExampleInstance West!</h1>' | sudo tee /usr/share/nginx/html/index.html"
 ]

    connection {
      type        = "ssh"
      user        = "ec2-user"
      private_key = file("${path.module}/tf-key2.pem")
      host        = self.public_ip
      timeout     = "2m"
    }
  }
}

resource "aws_instance" "example_east" {
  provider                  = aws.us_east_1
  ami                       = data.aws_ami.amazon_linux_east.id
  instance_type             = "t3.micro"
  subnet_id                 = aws_subnet.example_east.id
  vpc_security_group_ids    = [aws_security_group.example_east.id]
  associate_public_ip_address = true
  key_name                  = "tf-key"

  tags = {
    Name = "ExampleInstanceEast"
  }

  provisioner "remote-exec" {
    inline = [
     "sudo amazon-linux-extras enable nginx1",
    "sudo yum clean metadata",
    "sudo yum install -y nginx",
    "sudo systemctl start nginx",
    "sudo systemctl enable nginx",
    "echo '<h1>Hello from Terraform ExampleInstance East!</h1>' | sudo tee /usr/share/nginx/html/index.html"
  ]

    connection {
      type        = "ssh"
      user        = "ec2-user"
      private_key = file("${path.module}/tf-key.pem")
      host        = self.public_ip
      timeout     = "2m"
    }
  }
}

# Outputs
output "west_instance_ip" {
  value = aws_instance.example.public_ip
}

output "east_instance_ip" {
  value = aws_instance.example_east.public_ip
}