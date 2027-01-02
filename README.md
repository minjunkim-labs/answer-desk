# answer-desk

고객 문의에 FAQ 근거로 답하거나, 근거가 부족하면 운영자에게 넘기는 RAG 답변 서비스입니다.

- 상태: 설계 단계. 결정은 [docs/adr/](docs/adr/)에 있습니다. [0005](docs/adr/0005-python-fastapi-postgresql.md)에 따라 Python으로 다시 만듭니다. 지금 저장소에는 이전 결정(0002)의 Rails 앱 골격만 있고 기능은 아직 없습니다.
- 계획한 구성: Python, FastAPI, PostgreSQL(pgvector), 문의 테이블로 만든 작업 큐, 어댑터 뒤의 LLM(외부 API가 기본이고 로컬 모델로 바꿀 수 있음)과 로컬 임베딩
- 데이터: 국민권익위원회 「청탁금지법 질의응답」(공공데이터포털 15144457). 출처, 이용 허락, 기준일은 데이터를 넣는 PR에서 함께 적습니다.

## 개발 환경

- 툴체인: [mise](https://mise.jdx.dev)가 `.mise.toml`의 Ruby를 설치한다.
- PostgreSQL이 떠 있어야 한다. 연결은 로컬 소켓이 기본이고 `PGHOST`/`PGUSER`/`PGPASSWORD`로 바꾼다. `DATABASE_URL`은 개발과 시험이 같은 데이터베이스를 쓰게 되므로 쓰지 않는다.
- 시험은 시험 DB를 지우고 migration을 처음부터 돌려 `tmp/schema.rb.migrated`에 덤프한 뒤 `db/schema.rb`와 같은지 확인하고 시작한다(git 상태와 무관). migration을 바꾸면 `db/schema.rb`도 함께 갱신해 커밋한다.
- 명령은 [AGENTS.md](AGENTS.md)의 「명령」 칸과 같다: `python3 -I .baseline/baseline.py run setup|check|test`.
