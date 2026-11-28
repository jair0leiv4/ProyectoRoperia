# Docker Swarm – RopaClínica

Despliegue distribuido de los 5 microservicios (y sus 5 bases MySQL) en un clúster Docker Swarm con un nodo **manager** y uno o más nodos **worker** (instancias EC2 en AWS).
Archivo de definición: [`../docker-compose.swarm.yml`](../docker-compose.swarm.yml). El `docker-compose.yml` de la raíz sigue siendo solo para uso local.

## Arquitectura del clúster

| Pieza | Dónde corre | Detalle |
|---|---|---|
| 5 bases MySQL (`mysql-*`) | **Manager** (restricción `node.role == manager`) | 1 réplica c/u, volumen propio, sin puertos publicados |
| 5 microservicios (`*-service`) | Cualquier nodo (manager o worker) | `inventario-service` con 2 réplicas, el resto con 1; se escalan en caliente |
| Red `ropaclinica-net` | Overlay entre todos los nodos | Los servicios se encuentran por nombre (p. ej. `mysql-auth`) |
| Puertos 8081–8085 | Publicados por la *routing mesh* | Responden desde cualquier nodo del clúster |

## Requisitos en AWS

- 2 instancias EC2 **x86** (por ejemplo `t3.medium` o mayor; evita `t4g`/Graviton) con Ubuntu 22.04 y Docker instalado.
- Security Group (reglas de entrada):
  - `22/tcp` solo desde tu IP.
  - **Entre los nodos del clúster** (origen = el mismo Security Group): `2377/tcp`, `7946/tcp`, `7946/udp`, `4789/udp`.
  - `8081-8085/tcp` desde donde vayas a probar (temporal, hasta tener el API Gateway).
  - **No abras** los puertos de MySQL.
- Cuenta gratuita en Docker Hub (repositorios públicos). Las imágenes no llevan secretos: estos se entregan al desplegar.

## Paso a paso

**1. Publicar las imágenes** (desde tu PC con Git Bash; más adelante lo hace el pipeline CI/CD)
```bash
docker login
# en el .env agrega: DOCKERHUB_USER=tu_usuario   (y opcional TAG=1.0.0)
bash swarm/build-and-push.sh
```

**2. Iniciar el clúster en el nodo manager**
```bash
git clone https://github.com/jair0leiv4/ProyectoRoperia.git && cd ProyectoRoperia
bash swarm/01-init-manager.sh
```
El script muestra los comandos `docker swarm join` para workers y para otros managers.

**3. Añadir un nodo worker** (en la otra instancia, con su Docker instalado)
```bash
git clone https://github.com/jair0leiv4/ProyectoRoperia.git && cd ProyectoRoperia
bash swarm/02-join-node.sh <IP_PRIVADA_MANAGER> <TOKEN_WORKER>
```
Equivalente directo: `docker swarm join --token <TOKEN_WORKER> <IP_PRIVADA_MANAGER>:2377`

**4. (Opcional) Añadir otro nodo manager**, para alta disponibilidad del plano de control
```bash
# en el manager actual:
docker swarm join-token manager
# en el nodo nuevo, ejecutar el comando que muestra
```
Se recomienda un número impar de managers (1, 3 o 5).

**5. Verificar los nodos** (en el manager)
```bash
docker node ls
```

**6. Desplegar el stack** (en el manager)
```bash
cp .env.example .env     # completa DOCKERHUB_USER y cambia las claves de laboratorio
bash swarm/03-deploy.sh
```

**7. Comprobar que corre**
```bash
docker stack services ropaclinica      # réplicas actuales/deseadas
docker stack ps ropaclinica            # en qué nodo corre cada tarea
curl http://localhost:8082/api/publico/estado
```
Swagger: `http://<IP_PUBLICA_DE_CUALQUIER_NODO>:8081/swagger-ui.html`

**8. Escalar** (hacia arriba o abajo, sin detener el servicio)
```bash
bash swarm/04-scale.sh inventario-service 4
bash swarm/04-scale.sh inventario-service 2
```

**9. Actualizar a una versión nueva** (actualización gradual, con rollback automático si falla)
```bash
TAG=1.0.1 bash swarm/03-deploy.sh
# o un solo servicio:
docker service update --image <usuario>/ropaclinica-auth-service:1.0.1 ropaclinica_auth-service
```

**10. Quitar todo**
```bash
docker stack rm ropaclinica
docker swarm leave --force      # en cada nodo, si quieres desarmar el clúster
```

## Decisiones técnicas

- **Escalabilidad:** cada microservicio es un *service* independiente; se ajustan réplicas con `docker service scale`. La *routing mesh* reparte las peticiones entre réplicas de cualquier nodo.
- **Disponibilidad:** `restart_policy: any` reinicia tareas caídas; las bases de datos y las apps se reintentan solas hasta que la BD esté lista; los `HEALTHCHECK` permiten a Swarm reemplazar tareas que no responden; con 2 o más réplicas y 2 nodos, el servicio sobrevive a la caída de un nodo worker.
- **Mantenibilidad:** la infraestructura queda como código (un solo YAML versionado en Git); imágenes versionadas con `TAG`; actualizaciones `start-first` con `failure_action: rollback`; límites de memoria por servicio para que un microservicio no consuma toda la instancia.
- **Seguridad:** bases de datos sin puertos publicados y en una red overlay privada; secretos fuera del repositorio (variables del `.env`, que no se versiona); imágenes que corren con usuario sin privilegios.
- **Limitación conocida:** cada base MySQL es una sola réplica fija en el manager (sus datos viven en un volumen local). Para producción real se reemplazaría por un servicio administrado (por ejemplo Amazon RDS).
