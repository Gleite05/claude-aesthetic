# claude-aesthetic

Personalização visual do **Claude Desktop** no Windows 11: vidro *a sério* atrás da janela, com o desktop desfocado ao vivo, e conversas com balões estilo iMessage.

São duas peças independentes:

| Peça | O que faz | Onde corre |
| --- | --- | --- |
| **`liquid-glass`** (mod do Claude Code) | Tema azul-noite / branco fosco que segue o modo claro/escuro do sistema, balões estilo iMessage com cauda e brilho de vidro, linhas de ferramentas discretas e sons suaves ao enviar e receber | Claude Desktop (qualquer sistema) |
| **`vidro.ps1`** (Windows 11) | Uma janela invisível com o acrílico do Windows segue a janela do Claude por trás dela, e o Claude fica semi-transparente: vês o teu desktop desfocado através dele, ao vivo | Windows 11 22H2 ou mais recente |

Juntas dão o efeito "liquid glass" completo. O tema sozinho também funciona, só sem a transparência.

## Instalar o tema

Num terminal com o Claude Code:

```
/plugin install liquid-glass --marketplace Gleite05/claude-aesthetic
```

Responde `y` para adicionar a marketplace e escolhe o âmbito de utilizador.

A partir de uma shell:

```
claude plugin install liquid-glass --marketplace Gleite05/claude-aesthetic
```

Na app de desktop, onde o `/plugin` não corre: carrega no **+** ao lado da caixa de mensagem → **Plugins** → **Add marketplace** com `Gleite05/claude-aesthetic` → **Add plugin**.

Para o tema seguir o claro/escuro do sistema, põe o aspeto da app em **Sistema** nas definições.

- `/liquid-glass off` desliga o tema; `/liquid-glass` volta a ligá-lo.
- Os sons só tocam com o altifalante da barra de título da sessão ligado.

## Instalar o vidro (Windows 11)

Descarrega este repositório e, numa janela do PowerShell normal, na pasta dele:

```powershell
powershell -ExecutionPolicy Bypass -File .\vidro\instalar.ps1
```

Fica a arrancar sozinho quando entras no Windows. Para afinar a transparência (mais baixo = mais vidro):

```powershell
powershell -ExecutionPolicy Bypass -File .\vidro\instalar.ps1 -Alpha 200 -AlphaFundo 160
```

- `-Alpha`: opacidade do Claude quando o estás a usar (120 a 254, por omissão 215 ≈ 84%).
- `-AlphaFundo`: quando estás noutra janela (por omissão 170 ≈ 66%). A passagem entre os dois é suave.
- No modo claro do Windows, o vidro fica um pouco mais transparente e o acrílico passa a claro.

Para o tirar (o Claude volta a ficar opaco):

```powershell
powershell -ExecutionPolicy Bypass -File .\vidro\desinstalar.ps1
```

### Como funciona

O Claude Desktop pinta a janela opaca, por isso o Windows não consegue desfocar o que está por trás dela. O `vidro.ps1` cria uma janela-fantasma sem rato nem foco, com o acrílico do Windows 11 (`DWMSBT_TRANSIENTWINDOW`), colada **por baixo** da janela do Claude: segue-a quando a moves, redimensionas, minimizas ou trazes para a frente. O Claude fica semi-transparente (`WS_EX_LAYERED`), e o que se vê através dele é esse acrílico: o desktop desfocado, ao vivo. Não envia nada para lado nenhum e não lê o que escreves.

## Notas

- Testado no Claude Desktop para Windows 11. O tema usa a API de mods do Claude Code (`$.theme.set` com `style`, `colors` e `sound`).
- O tema pinta todas as superfícies com a mesma cor do vidro de propósito: duas cores escuras quase iguais encontram-se num degradê que, em 8 bits, aparece como riscas verticais.

---

**English, in short:** a Claude Code mod (`liquid-glass`) that gives Claude Desktop a night-blue / frosted-white theme following the system's light/dark mode, with iMessage-style bubbles and soft sound cues, plus a Windows 11 script (`vidro.ps1`) that puts a live acrylic blur behind the Claude window and makes the window translucent, so you see your desktop frosted through it. Install the mod with `/plugin install liquid-glass --marketplace Gleite05/claude-aesthetic`; install the glass with `vidro\instalar.ps1`.

Licença MIT.
