# Dev tooling (kubectl, cloud CLIs, databases, IaC, ...) lives in each
# project's dev flake.
{
  pkgs,
  ...
}: {
  home.packages = with pkgs; [
    docker
    docker-compose
    devenv
  ];
}
