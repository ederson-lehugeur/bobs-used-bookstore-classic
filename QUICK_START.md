# Inicio Rapido - Bob's Used Books Classic

Este projeto inclui scripts que fazem tudo por voce: instalam o Docker (se necessario), sobem o banco de dados e a aplicacao, e abrem o navegador automaticamente.

## Requisitos

- Conexao com a internet (para baixar imagens Docker na primeira vez)
- Aproximadamente 2 GB de espaco em disco

O Docker sera instalado automaticamente pelo script caso nao esteja no seu computador.

---

## Linux / macOS

Abra o terminal na pasta do projeto e execute:

```bash
./start.sh
```

Se aparecer erro de permissao, execute primeiro:

```bash
chmod +x start.sh
./start.sh
```

---

## Windows

Clique com o botao direito no arquivo `start.ps1` e selecione **Executar com PowerShell**.

Ou abra o PowerShell na pasta do projeto e execute:

```powershell
powershell -ExecutionPolicy Bypass -File start.ps1
```

---

## O que os scripts fazem

1. Verificam se o Docker esta instalado. Se nao estiver, perguntam se voce deseja instalar.
2. Verificam se o Docker esta rodando e tentam iniciar se necessario.
3. Sobem o banco de dados (SQL Server) e a aplicacao web em containers.
4. Aguardam a aplicacao ficar pronta.
5. Abrem o navegador em **http://localhost:8080**.

A primeira execucao pode levar alguns minutos por conta do download das imagens e do build.

---

## Comandos uteis apos a inicializacao

| Acao | Comando |
|---|---|
| Parar tudo | `docker compose down` |
| Ver logs | `docker compose logs -f` |
| Reiniciar | `docker compose --profile full up -d` |
| Limpar tudo (inclusive dados) | `docker compose down -v` |

---

## Problemas comuns

| Problema | Solucao |
|---|---|
| "permissao negada" no Linux | Execute `chmod +x start.sh` |
| Docker Desktop nao inicia (Windows) | Reinicie o computador apos a instalacao |
| Porta 8080 em uso | Pare o outro servico ou altere a porta no `docker-compose.yml` |
| Build muito lento | Normal na primeira vez. Execucoes seguintes sao mais rapidas |
