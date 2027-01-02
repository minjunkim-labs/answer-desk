# answer-desk

고객 문의에 FAQ 근거로 답하거나, 근거가 부족하면 운영자에게 넘기는 RAG 답변 서비스입니다.

- 상태: 만드는 중. 결정은 [docs/adr/](docs/adr/)에 있습니다. 문의를 접수해 답변함 또는 넘김으로 끝내는 길이 가짜 LLM으로 돕니다. FAQ 검색, 근거 판정, 재처리, 운영자 콘솔은 아직 없습니다.
- 계획한 구성: Rails, PostgreSQL(pgvector), Solid Queue, 로컬 LLM(어댑터 뒤)

## 개발 환경

- 툴체인: [mise](https://mise.jdx.dev)가 `.mise.toml`의 Ruby를 설치한다.
- PostgreSQL이 떠 있어야 한다. 연결은 로컬 소켓이 기본이고 `PGHOST`/`PGUSER`/`PGPASSWORD`로 바꾼다. `DATABASE_URL`은 개발과 시험이 같은 데이터베이스를 쓰게 되므로 쓰지 않는다.
- 시험은 시험 DB를 지우고 migration을 처음부터 돌려 `tmp/schema.rb.migrated`에 덤프한 뒤 `db/schema.rb`와 같은지 확인하고 시작한다(git 상태와 무관). migration을 바꾸면 `db/schema.rb`도 함께 갱신해 커밋한다.
- 명령은 [AGENTS.md](AGENTS.md)의 「명령」 칸과 같다: `python3 -I .baseline/baseline.py run setup|check|test`.

## 문의 접수

- `POST /api/inquiries`에 JSON `{"body": "문의 글"}`을 보내면 문의를 저장하고 큐에 넣은 뒤 `202`와 `id`, `status`를 돌려준다. 글이 없거나, 4000자를 넘거나, NUL 문자가 들어 있으면 `422`다.
- `GET /api/inquiries/<id>`는 `status`, `answer`, `handoff_reason`을 돌려준다. `handoff_reason`은 넘긴 까닭이고 지금은 `llm_timeout`(LLM 시간 초과)과 `empty_answer`(빈 응답) 둘이다. `status`는 `received`(접수됨), `processing`(처리 중), `answered`(답변함), `handed_off`(넘김) 가운데 하나다. 뒤의 둘로 끝난 문의는 다시 바뀌지 않는다.
- LLM은 아직 가짜뿐이다. 환경 변수 `FAKE_LLM_MODE`가 `answer`(기본)면 답하고, `timeout`이나 `empty`면 실패를 흉내 내어 문의가 넘김으로 끝난다.
