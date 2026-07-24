# GSI por fastbootd no SM-X115

## Princípio

A GSI substitui principalmente a partição lógica `system`. Ela não fornece automaticamente o kernel, vendor, vendor_boot nem os módulos MediaTek/Samsung.

Para usar o kernel 6.12 desta fonte, a base do aparelho deve ser Samsung Android 16 com componentes e módulos correspondentes. A One UI 7/Android 15 atual serve para testes e backup, mas não para gravar diretamente esse boot 6.12.

## Ordem recomendada

### 1. Base Android 16 stock

Instale a firmware Samsung Android 16 completa correspondente ao SM-X115 e à revisão de bootloader. Mantenha os pacotes BL/AP/CP/CSC guardados.

### 2. Testar a base stock

Inicialize a firmware uma vez e confirme que tela, toque, Wi-Fi, modem, áudio e armazenamento funcionam antes de modificar recovery ou system.

### 3. Extrair as imagens do AP

```bash
bash scripts/08_extrair_imagens_firmware.sh \
  "/caminho/AP_X115....tar.md5" \
  "$HOME/android/x115-stock-images"
```

### 4. Patch-Recovery

Use `recovery.img` quando presente. Use `vendor_boot.img` apenas quando a firmware armazenar o ramdisk de recovery nela.

```bash
bash scripts/14_patch_recovery_local.sh \
  "$HOME/android/x115-stock-images/recovery.img" \
  "$HOME/android/x115-fastbootd"
```

O resultado será um `.tar.md5` para Odin.

### 5. AVB/vbmeta

O repositório inclui um gerador, mas ele não substitui a análise da cadeia AVB da firmware:

```bash
bash scripts/10_criar_vbmeta_disabled.sh \
  "$HOME/android/x115-stock-images/vbmeta.img" \
  "$HOME/android/x115-vbmeta"
```

Antes de usar, compare com o procedimento exigido pela firmware e pelo Patch-Recovery. Não grave uma vbmeta genérica de outro aparelho.

### 6. Instalar pelo Odin

Use o pacote gerado para a partição correspondente. Desative reinicialização automática quando necessário e entre diretamente no recovery modificado após o flash para impedir que o sistema restaure o recovery stock.

Os campos exatos do Odin dependem do artefato gerado e da cadeia AVB. Não misture imagens de firmwares diferentes.

### 7. Entrar em fastbootd

No recovery corrigido, use a opção de fastboot/fastbootd quando disponível ou:

```bash
adb reboot fastboot
```

### 8. Confirmar userspace fastboot

```bash
bash scripts/11_auditar_fastbootd.sh
```

A etapa deve confirmar:

```text
is-userspace: yes
```

Não prossiga no bootloader fastboot tradicional.

### 9. Validar a imagem GSI

Descompacte completamente a GSI e execute:

```bash
bash scripts/12_verificar_gsi.sh "/caminho/system.img"
```

A variante deve ser ARM64. A imagem ser reconhecida como sparse/ext4/EROFS não garante compatibilidade funcional.

### 10. Gerar o plano

```bash
bash scripts/16_gerar_plano_flash_gsi.sh \
  fastbootd-vars.txt \
  "/caminho/system.img"
```

O script detecta `system`, `system_a` ou `system_b`, mas apenas imprime comandos. Ele não grava o tablet.

### 11. Primeiro boot

Faça o primeiro boot da GSI usando o kernel Android 16 stock. Isso separa problemas da GSI de problemas causados pelo kernel customizado.

### 12. KernelSU Next + SUSFS

Somente após a GSI iniciar corretamente:

1. reempacote o `boot.img` da mesma firmware Android 16 com o `Image.gz` customizado;
2. confirme o formato do kernel extraído;
3. gere o pacote Odin;
4. instale o boot customizado;
5. instale o KernelSU Next Manager compatível;
6. valide root antes de instalar módulos SUSFS de userspace.

## Falhas e retorno

- Bootloop após GSI: restaure `system`/super ou reflashe firmware stock completa.
- Sem recovery: reflashe recovery/vendor_boot stock da mesma firmware.
- Sem boot após kernel customizado: restaure `boot.img` stock.
- Falha AVB: restaure toda a cadeia stock correspondente, não apenas um vbmeta aleatório.
