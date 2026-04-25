# mkvmansible-galaxy collection install community.general
packer build build.pkr.hcl
packer init build.pkr.hcl
ansible-galaxy collection install ansible.posix
