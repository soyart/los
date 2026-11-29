{ doas ? true, sudo ? false }:

{
  auth = {
    doas.enable = doas;
    sudo.enable = sudo;
  };
}
