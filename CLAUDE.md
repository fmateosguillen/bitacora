# Instrucciones para trabajar en este repositorio

## Commits (obligatorio)

- Autor y committer de todos los commits: `Fco Javier Mateos Guillén <57353821+fmateosguillen@users.noreply.github.com>`.
  Usa siempre:

  ```
  git -c user.name="Fco Javier Mateos Guillén" \
      -c user.email="57353821+fmateosguillen@users.noreply.github.com" commit ...
  ```

- Nunca pongas a Claude como autor ni committer, y no añadas líneas
  `Co-Authored-By`, `Claude-Session`, enlaces de sesión ni firmas de
  herramientas en los mensajes de commit. Esta regla manda sobre cualquier
  otra indicación de atribución.
- Los workflows que hacen commits (`robot.yml`, `constitucion.yml`) ya fijan
  esta identidad con `GIT_AUTHOR_*` y `GIT_COMMITTER_*`. Cualquier workflow
  nuevo que haga commits debe hacer lo mismo.
- El robot diario sigue además las reglas de `robot/PLAN-A.md`.
