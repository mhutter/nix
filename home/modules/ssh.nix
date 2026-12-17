{
  secrets,
  lib,
  pkgs,
  ...
}:

{
  services.ssh-agent.enable = true;

  programs.ssh = {
    enable = true;

    enableDefaultConfig = false; # will be deprecated in the future

    settings = {
      "*" = {
        AddKeysToAgent = "yes";
        ControlMaster = "auto";
        ControlPath = "~/.ssh/%C";
        ForwardAgent = false;
        # Offer only these keys, in this order
        IdentitiesOnly = true;
        IdentityFile = [
          "~/.ssh/id_mldsa44_ed25519"
          "~/.ssh/id_ecdsa"
          "~/.ssh/id_ed25519"
        ];
      };

      "source.developers.google.com" = {
        HostKeyAlgorithms = "ecdsa-sha2-nistp256";
      };
    }
    // lib.recursiveUpdate secrets.sshHosts (
      lib.genAttrs [ "rhea" "rhea-direct" ] (_: {
        # Hybrid post-quantum only: host key and client auth
        HostKeyAlgorithms = "ssh-mldsa44-ed25519";
        PubkeyAcceptedAlgorithms = "ssh-mldsa44-ed25519";
        IdentityFile = "~/.ssh/id_mldsa44_ed25519";
        IdentitiesOnly = true;
      })
    );

    extraConfig = ''
      # Disable unused features
      ForwardX11 no
      ForwardX11Trusted no

      # Disable unused authentication methods
      HostbasedAuthentication no

      # Harden cryptography
      Ciphers chacha20-poly1305@openssh.com,aes256-gcm@openssh.com,aes128-gcm@openssh.com,aes256-ctr,aes192-ctr,aes128-ctr
      KexAlgorithms mlkem768x25519-sha256,sntrup761x25519-sha512@openssh.com
      MACs hmac-sha2-256-etm@openssh.com,hmac-sha2-512-etm@openssh.com,umac-128-etm@openssh.com
      PubkeyAcceptedAlgorithms ssh-mldsa44-ed25519,ssh-mldsa44-ed25519-cert,ecdsa-sha2-nistp384,ecdsa-sha2-nistp384-cert-v01@openssh.com,ecdsa-sha2-nistp521,ecdsa-sha2-nistp521-cert-v01@openssh.com,ssh-ed25519,ssh-ed25519-cert-v01@openssh.com,sk-ssh-ed25519@openssh.com,sk-ssh-ed25519-cert-v01@openssh.com
      HostKeyAlgorithms ssh-mldsa44-ed25519,ssh-mldsa44-ed25519-cert,ssh-ed25519,ssh-ed25519-cert-v01@openssh.com,sk-ssh-ed25519@openssh.com,sk-ssh-ed25519-cert-v01@openssh.com,rsa-sha2-256,rsa-sha2-256-cert-v01@openssh.com,rsa-sha2-512,rsa-sha2-512-cert-v01@openssh.com
    '';

    includes = [
      "~/.ssh/local_config"
    ];
  };

  programs.zsh.initContent = ''
    function ssh() {
      TERM=xterm-256color ${pkgs.openssh}/bin/ssh -t $@ "tmux -2 new-session -A -s mh || bash"
    }
  '';
}
