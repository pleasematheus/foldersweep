# Verificação formal do FolderSweep

As especificações do [OpenSpec de varredura](../openspec/specs/empty-folder-sweep/spec.md)
e de [seleção](../openspec/specs/disk-selection/spec.md) definem as propriedades.
O modelo Lean segue a separação usada pelo [Anneal](https://github.com/google/anneal)
entre especificação, prova e contratos para operações externas. A correspondência
com o Rust foi revisada no código e exercitada pelos testes do aplicativo.

| Propriedade | Prova Lean | Ponto correspondente no Rust |
| --- | --- | --- |
| Cada alvo tem uma única raiz de travessia ancestral ou igual. As raízes não se repetem. | [`Selection.lean`](FolderSweep/Selection.lean) | `dedupe_nested` e `Path::starts_with` |
| Uma tentativa de remoção fica abaixo de um alvo e exige um diretório comum, fora das classes A e B. Isso vale mesmo com falha ao ler o diretório. A travessia poda a classe B. | [`Walk.lean`](FolderSweep/Walk.lean) | `Walker::walk`, `finish_directory`, `ExactGuard` e `validate_sweep_root` |
| Em uma árvore estável, uma passada esgota a cascata se todas as remoções elegíveis tiverem sucesso. Arquivos, reparse points, subárvores podadas e diretórios protegidos permanecem. | [`Cascade.lean`](FolderSweep/Cascade.lean) | Processamento de filhos antes do pai, seguido de `remove_dir` |
| Depois do pedido de cancelamento, nenhuma nova remoção é reservada. A worker pode concluir até uma remoção já reservada. | [`Cancellation.lean`](FolderSweep/Cancellation.lean) | `Cancellation::request` e `Cancellation::remove_dir` |
| Uma remoção contabilizada como sucesso exige vacuidade na decisão do kernel. `DirectoryNotEmpty` não conta como erro. Um diretório com o bit de reparse point não é comum. | [`Effects.lean`](FolderSweep/Effects.lean) | `std::fs::remove_dir`, `finish_directory` e `entry_is_plain_directory` |

## Contratos e escopo

- A prova usa caminhos na forma de listas de componentes. A seleção usa a
  igualdade de `Path` do Rust. A proteção de classe A converte os caminhos
  para minúsculas antes de compará-los. A correspondência pressupõe que os
  caminhos protegidos são reconhecidos pelos predicados do projeto. Nomes
  alternativos do mesmo objeto, a resolução de
  Known Folders e a configuração dos volumes ficam fora desse contrato.
- A segurança em relação ao objeto depende de os componentes continuarem
  apontando para os mesmos diretórios entre a leitura dos atributos e a
  operação por caminho. O conteúdo pode mudar. A vacuidade de um diretório
  comum é decidida na chamada de remoção. [Documentação de `RemoveDirectoryW`](https://learn.microsoft.com/en-us/windows/win32/api/fileapi/nf-fileapi-removedirectoryw)
- O modelo de cancelamento usa a ordem das operações que modificam o mesmo
  `AtomicU8`. A reserva é a transição bem-sucedida de `READY` para `REMOVING`.
  A latência da interface e das operações de disco fica fora da prova.
- O Lean verifica o modelo escrito em `formal/`. A ligação com o binário é uma
  revisão de correspondência, com testes de regressão. Compilação Rust, NTFS,
  Slint, persistência do log e a enumeração de discos ficam fora da prova.

## Correções encontradas na revisão

- A proteção exata usava texto em minúsculas. Um alvo interno com separador
  final podia ser deduplicado e depois apagado. A proteção agora compara
  `PathBuf` em minúsculas por componentes. O teste Rust reproduz o caso com
  um alvo real no sistema de arquivos.
- A travessia e a árvore da interface usavam `is_symlink()` para filtrar
  entradas. No Windows, esse método só cobre reparse points de determinados
  tipos. As duas usam agora os mesmos atributos que a validação de raízes,
  obtidos do `DirEntry` sem uma chamada de sistema adicional.
  [Documentação de `DirEntry::metadata`](https://doc.rust-lang.org/std/fs/struct.DirEntry.html#method.metadata)

## Executar

Abra a raiz do repositório no WSL com Docker disponível. Use os comandos abaixo.

```bash
docker build --tag foldersweep-lean:4.35.0 ./formal
docker run --rm --network none --env LEAN_NUM_THREADS=1 \
  --mount "type=bind,src=$PWD/formal,dst=/proof" \
  foldersweep-lean:4.35.0 sh -ec 'lake build && lake env leanchecker --verbose FolderSweep'
```

O Docker baixa o Lean na primeira construção da imagem. A verificação usa a
versão em `lean-toolchain`, roda sem rede e trata avisos Lean como erros.
As provas principais são auditadas para aceitar apenas dependências nos
axiomas padrão `propext`, `Quot.sound` e `Classical.choice`.
O `leanchecker` revalida as declarações dos módulos compilados.
[`Examples.lean`](FolderSweep/Examples.lean) inclui casos concretos de seleção,
cascata e preservação de alvos. Execute `cargo test --locked` no Windows para
verificar o comportamento do aplicativo nos testes Rust.
