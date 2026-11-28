# power-profile-manager

Troca automática do perfil do [Tuned](https://tuned-project.org/) em notebooks Linux (testado no Fedora Workstation) conforme a fonte de energia e o nível da bateria.

## Regras

| Situação | Perfil Tuned |
|---|---|
| Na tomada (AC) | `throughput-performance` |
| Na bateria, carga > 20% | `balanced-battery` |
| Na bateria, carga <= 20% | `powersave` |
| Carregador acabou de ser removido | `balanced-battery` (a regra de 20% vale a partir da próxima checagem) |

> **Por que `balanced-battery`?** Com o `tuned-ppd` (ponte com o menu de energia do GNOME/KDE), o modo "Equilibrado" na bateria corresponde a `balanced-battery`. Usar `balanced` puro faz o menu exibir "Personalizado".

O script só chama `tuned-adm profile` quando o perfil realmente precisa mudar.

## Arquivos

| Arquivo | Destino | Função |
|---|---|---|
| `auto-power-profile.sh` | `/usr/local/bin/` | Lê o estado de energia e aplica o perfil |
| `99-power-profile.rules` | `/etc/udev/rules.d/` | Dispara o serviço ao plugar/desplugar o carregador |
| `battery-watcher.service` | `/etc/systemd/system/` | Executa o script (oneshot) |
| `battery-watcher.timer` | `/etc/systemd/system/` | Executa o serviço a cada 2 min (ligado só na bateria) |
| `install.sh` | — | Instala tudo e ativa os serviços |

## Instalação

```bash
git clone https://github.com/castrocristiano/power-profile-manager.git
cd power-profile-manager
sudo ./install.sh
```

O instalador copia os arquivos, recarrega udev (`udevadm control --reload-rules`) e systemd (`daemon-reload`), e habilita `tuned.service` e `battery-watcher.timer`.

## Ajustes para o seu hardware

Os caminhos ficam no início de `auto-power-profile.sh`:

```bash
AC=/sys/class/power_supply/ACAD/online
BAT=/sys/class/power_supply/BAT1/capacity
```

Confira os nomes no seu equipamento com `ls /sys/class/power_supply/` (podem ser `AC`, `ADP1`, `BAT0`...). Se o nome do carregador mudar, atualize também `KERNEL=="ACAD"` na regra udev. O limite está em `THRESHOLD=20`.

## Funcionamento

1. O udev detecta a mudança no carregador e inicia `battery-watcher.service`.
2. O script lê AC e bateria, escolhe o perfil e ignora a troca se já estiver ativo.
3. Na bateria, o script liga `battery-watcher.timer` (checagem a cada 2 min, para detectar a queda a 20%). Na tomada, desliga o timer.
4. Trocas ficam registradas no journal: `journalctl -t auto-power-profile`.

## Desinstalação

```bash
sudo systemctl disable --now battery-watcher.timer
sudo rm /usr/local/bin/auto-power-profile.sh /etc/udev/rules.d/99-power-profile.rules \
        /etc/systemd/system/battery-watcher.{service,timer}
sudo udevadm control --reload-rules && sudo systemctl daemon-reload
```

## Licença

[GNU GPL v3](LICENSE).
