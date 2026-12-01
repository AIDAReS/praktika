-- Таблица пользователей
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    password_hash TEXT NOT NULL,
    role VARCHAR(20) NOT NULL CHECK (role IN ('CLIENT', 'OPERATOR', 'ADMIN'))
);

-- Таблица обращений
CREATE TABLE tickets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    client_id UUID NOT NULL REFERENCES users(id),
    operator_id UUID REFERENCES users(id),
    subject VARCHAR(200) NOT NULL,
    description TEXT NOT NULL,
    status VARCHAR(30) NOT NULL DEFAULT 'NEW'
        CHECK (status IN (
            'NEW',
            'ACCEPTED',
            'IN_PROGRESS',
            'WAITING_CLIENT',
            'RESOLVED',
            'CLOSED',
            'REOPENED'
        )),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    closed_at TIMESTAMP
);

-- Таблица сообщений чата
CREATE TABLE messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    ticket_id UUID NOT NULL REFERENCES tickets(id) ON DELETE CASCADE,
    sender_id UUID NOT NULL REFERENCES users(id),
    content TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- История изменения статусов обращений
CREATE TABLE ticket_status_history (
    id SERIAL PRIMARY KEY,
    ticket_id UUID NOT NULL REFERENCES tickets(id) ON DELETE CASCADE,
    old_status VARCHAR(30),
    new_status VARCHAR(30) NOT NULL,
    changed_by UUID REFERENCES users(id),
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Таблица результатов анализа диалогов
CREATE TABLE analyses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    ticket_id UUID NOT NULL REFERENCES tickets(id) ON DELETE CASCADE,
    analysis_type VARCHAR(20) NOT NULL
        CHECK (analysis_type IN ('PRELIMINARY', 'FINAL')),
    status VARCHAR(20) NOT NULL DEFAULT 'PENDING'
        CHECK (status IN ('PENDING', 'PROCESSING', 'COMPLETED', 'FAILED')),
    score NUMERIC(5,2) CHECK (score >= 0 AND score <= 100),
    model VARCHAR(100),
    rubric_version VARCHAR(20) DEFAULT '1.0',
    summary TEXT,
    strengths TEXT,
    improvements TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMP
);

-- Оценки по отдельным критериям
CREATE TABLE analysis_criteria (
    id SERIAL PRIMARY KEY,
    analysis_id UUID NOT NULL REFERENCES analyses(id) ON DELETE CASCADE,
    criterion VARCHAR(100) NOT NULL,
    score NUMERIC(5,2),
    max_score NUMERIC(5,2) NOT NULL,
    comment TEXT,
    CHECK (
        (score IS NULL AND max_score > 0)
        OR (score >= 0 AND score <= max_score)
    )
);

-- Сообщения, на которые ссылается анализ
CREATE TABLE analysis_evidence (
    id SERIAL PRIMARY KEY,
    analysis_criteria_id INTEGER NOT NULL
        REFERENCES analysis_criteria(id) ON DELETE CASCADE,
    message_id UUID NOT NULL REFERENCES messages(id),
    comment TEXT
);

CREATE INDEX idx_tickets_client_id ON tickets(client_id);
CREATE INDEX idx_tickets_operator_id ON tickets(operator_id);
CREATE INDEX idx_tickets_status ON tickets(status);
CREATE INDEX idx_messages_ticket_id ON messages(ticket_id);
CREATE INDEX idx_analyses_ticket_id ON analyses(ticket_id);
CREATE INDEX idx_analysis_criteria_analysis_id
    ON analysis_criteria(analysis_id);
