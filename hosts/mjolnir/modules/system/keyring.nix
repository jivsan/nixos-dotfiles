{ ... }:

# a password store for apps that want to encrypt what they save (t3 code refuses to save its ssh
# connections without one). ly unlocks it with my login password
{
  services.gnome.gnome-keyring.enable = true;
  services.gnome.gcr-ssh-agent.enable = false;   # ssh stays as it is
}
