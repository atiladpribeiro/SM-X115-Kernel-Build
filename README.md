# Galaxy Tab A9 SM-X115 — Kernel 6.12 + KernelSU Next + SUSFS

Scripts reproduzíveis para compilar no **CachyOS/Arch Linux** o código-fonte Samsung Android 16 do Galaxy Tab A9 LTE `SM-X115`, primeiro stock e depois com **KernelSU Next + SUSFS**.

## Fonte analisada

| Item | Valor |
|---|---|
| Modelo | Samsung Galaxy Tab A9 LTE `SM-X115` |
| Device | `gta9` |
| SoC | MediaTek MT8781 |
| Android da fonte | Android 16 |
| Kernel | Linux `6.12.23` |
| Projeto Samsung | `mgk_64_k612` |
| Build | Kleaf/Bazel |
| Clang | `r536225` |
| Rust | `1.82.0` |
| Saída | `Image.gz` |

> A One UI 7/Android 15 com kernel 5.10 pode continuar instalada enquanto o kernel 6.12 é apenas compilado. **Não grave o boot 6.12 sobre vendor/vendor_boot e módulos 5.10.**

---

# A. Baixar o repositório

Após os arquivos serem publicados:

```bash
cd ~/Documentos/Kernel
git clone https://github.com/atiladpribeiro/SM-X115-Kernel-Build.git
cd SM-X115-Kernel-Build
```

Download ZIP direto:

```text
https://github.com/atiladpribeiro/SM-X115-Kernel-Build/archive/refs/heads/main.zip
```

# B. Compilar — tablet não necessário

## 1. Diagnóstico

```bash
bash scripts/00_diagnostico.sh
```

## 2. Dependências

```bash
bash scripts/01_instalar_dependencias.sh
```

O script não usa ADB e não espera o tablet.

## 3. Código-fonte Samsung

Baixe no portal oficial Samsung Open Source:

```text
https://opensource.samsung.com/uploadSearch?searchValue=SM-X115
```

Arquivo esperado, aceitando variações de nome do navegador:

```text
SM-X115_SWA_16_Opensource.zip
SM-X115_SWA_16_Opensource(1).zip
```

Deixe o ZIP em `~/Documentos/Kernel/`. O script procura automaticamente. Depois que o asset for publicado na Release deste repositório, também será possível baixar com:

```bash
bash scripts/17_baixar_fonte_release.sh
```

## 4. Extrair a fonte

Com detecção automática:

```bash
bash scripts/02_extrair_fonte.sh
```

Ou informando o caminho:

```bash
bash scripts/02_extrair_fonte.sh \
  "$HOME/Documentos/Kernel/SM-X115_SWA_16_Opensource.zip" \
  "$HOME/android/SM-X115-A16"
```

Para apagar e recriar apenas o workspace de fonte:

```bash
bash scripts/02_extrair_fonte.sh \
  "$HOME/Documentos/Kernel/SM-X115_SWA_16_Opensource.zip" \
  "$HOME/android/SM-X115-A16" \
  --force
```

Resultado obrigatório:

```text
FONTE EXTRAÍDA OK
```

## 5. Sincronizar prebuilts AOSP

```bash
bash scripts/03_sincronizar_prebuilts.sh
```

O script baixa o layout oficial necessário e valida:

```text
clang-r536225
rustc 1.82.0
py3-cmd
bazel
```

Resultado obrigatório:

```text
PREBUILTS OK
```

## 6. Compilar o kernel Samsung stock

```bash
bash scripts/04_build_stock.sh
```

**Não prossiga** até aparecer:

```text
BUILD STOCK OK
```

Logs e checksum:

```text
~/android/SM-X115-A16/kernel_src/build-stock.log
~/android/SM-X115-A16/kernel_src/Image-stock.sha256
```

## 7. Integrar KernelSU Next + SUSFS

```bash
bash scripts/05_integrar_ksun_susfs.sh
```

O script:

- usa `pershoot/KernelSU-Next`, branch `dev-susfs`;
- usa `simonpunk/susfs4ksu`, branch `gki-android16-6.12-dev`;
- exige patch específico `50_add_susfs_in_gki-android16-6.12.patch`;
- executa `patch --dry-run --fuzz=0` antes de modificar a árvore;
- interrompe diante de qualquer `.rej` ou `.orig`;
- registra os commits exatos usados.

Resultado obrigatório:

```text
INTEGRAÇÃO OK
```

## 8. Compilar o kernel customizado

```bash
bash scripts/06_build_custom.sh
```

A configuração final é recusada se não contiver:

```text
CONFIG_KSU=y
CONFIG_KSU_SUSFS=y
CONFIG_KPROBES=y
CONFIG_OVERLAY_FS=y
CONFIG_THREAD_INFO_IN_TASK=y
```

Resultado obrigatório:

```text
BUILD CUSTOM OK
```

## 9. Restaurar a fonte stock em caso de erro

```bash
bash scripts/13_restaurar_fonte_stock.sh
```

---

# C. Colocar o ZIP Samsung em uma GitHub Release

O GitHub não aceita o ZIP de aproximadamente 358 MiB como arquivo normal do Git. Depois de publicar este repositório e autenticar o GitHub CLI:

```bash
bash scripts/15_publicar_fonte_release.sh \
  "$HOME/Documentos/Kernel/SM-X115_SWA_16_Opensource.zip"
```

Link gerado:

```text
https://github.com/atiladpribeiro/SM-X115-Kernel-Build/releases/download/samsung-source-android16-6.12/SM-X115_SWA_16_Opensource.zip
```

---

# D. Patch-Recovery antes da GSI

A execução local usa um commit fixado do projeto `solder3t/Patch-Recovery` e corrige o problema entre o nome `recovery-patched.img` e o arquivo realmente gerado `r-patched.img`.

Primeiro extraia da firmware Samsung Android 16 correspondente:

```bash
bash scripts/08_extrair_imagens_firmware.sh \
  "/caminho/AP_X115....tar.md5" \
  "$HOME/android/x115-stock-images"
```

Depois aplique o patch:

```bash
bash scripts/14_patch_recovery_local.sh \
  "$HOME/android/x115-stock-images/recovery.img" \
  "$HOME/android/x115-fastbootd"
```

Caso a firmware use `vendor_boot.img`:

```bash
bash scripts/14_patch_recovery_local.sh \
  "$HOME/android/x115-stock-images/vendor_boot.img" \
  "$HOME/android/x115-fastbootd"
```

O script valida que o binário `system/bin/recovery` realmente mudou. Se nenhum padrão for encontrado, ele interrompe em vez de gerar um falso sucesso.

Também existe o workflow manual **Patch Recovery** em GitHub Actions.

---

# E. Ordem segura para instalar a GSI

Use esta ordem para separar problemas:

1. Atualize/restaure uma **firmware Samsung Android 16 completa** compatível com a fonte 6.12.
2. Mantenha inicialmente o kernel Android 16 stock.
3. Extraia e aplique o Patch-Recovery.
4. Instale o recovery/vendor_boot corrigido e o vbmeta apropriado.
5. Entre em fastbootd.
6. Audite as partições sem gravar nada:

```bash
bash scripts/11_auditar_fastbootd.sh
```

7. Valide a GSI ARM64:

```bash
bash scripts/12_verificar_gsi.sh "/caminho/system.img"
```

8. Gere um plano de flash baseado nas partições realmente detectadas:

```bash
bash scripts/16_gerar_plano_flash_gsi.sh \
  fastbootd-vars.txt \
  "/caminho/system.img"
```

9. Execute manualmente o plano, uma linha por vez.
10. Faça o primeiro boot da GSI com o kernel Android 16 stock.
11. Somente depois que a GSI estiver funcionando, reempacote e instale o kernel com KernelSU Next + SUSFS.

Detalhes: [`docs/GUIA_GSI_FASTBOOTD.md`](docs/GUIA_GSI_FASTBOOTD.md).

---

# F. Coleta opcional do tablet

Com ADB autorizado:

```bash
bash scripts/07_coletar_estado_tablet.sh
```

Essa etapa é opcional durante o build. Ela se torna obrigatória antes de qualquer flash.

---

# Publicar este kit no repositório criado

Caso você tenha recebido este diretório como ZIP, execute dentro dele:

```bash
bash PUBLICAR_NO_GITHUB.sh
```

O script instala o GitHub CLI no CachyOS quando necessário, abre a autenticação no navegador, inicializa o Git e envia os arquivos para:

```text
https://github.com/atiladpribeiro/SM-X115-Kernel-Build
```

## Avisos

- Tenha BL/AP/CP/CSC stock prontos para restauração pelo Odin.
- Desbloqueio e modificações Samsung podem apagar dados e alterar permanentemente o Knox.
- SUSFS é experimental e seus patches podem mudar; os commits usados são registrados no build.
- Nunca use `|| true` nos patches para “forçar” a compilação.
