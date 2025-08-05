# Good Night Sleep Tracking Application

A Rails API application for tracking users' sleep patterns with social features like following friends and viewing their sleep records.

## Overview

Social sleep tracking app where users can:
- Clock in/out to track their sleep sessions
- Follow other users to see their sleep activity
- View friends' sleep records from the past week, sorted by duration

## API Documentation

Base URL: `http://localhost:3000/api/v1`

### 🛌 Sleep Tracking

#### Clock In/Out
Toggle sleep tracking - creates new sleep session or ends current active session.

**Endpoint:** `POST /api/v1/sleep_records`

**Request:**
```bash
curl -X POST http://localhost:3000/api/v1/sleep_records \
  -H "Content-Type: application/json" \
  -d '{"user_id": 1}'
```

**Response:** Returns ALL user's sleep records ordered by created_at
```json
[
  {
    "id": 1,
    "clock_in_time": "2025-08-05T22:00:00.000Z",
    "clock_out_time": "2025-08-06T06:30:00.000Z",
    "duration": 30600,
    "created_at": "2025-08-05T22:00:00.000Z"
  },
  {
    "id": 2,
    "clock_in_time": "2025-08-06T23:15:00.000Z",
    "clock_out_time": null,
    "duration": null,
    "created_at": "2025-08-06T23:15:00.000Z"
  }
]
```

#### Get User's Sleep History
Retrieve paginated sleep records for a specific user.

**Endpoint:** `GET /api/v1/users/:user_id/sleep_records`

**Parameters:**
- `page` (optional): Page number (default: 1)
- `per_page` (optional): Records per page (default: 50, max: 100)

**Request:**
```bash
curl "http://localhost:3000/api/v1/users/1/sleep_records?page=1&per_page=10"
```

**Response:**
```json
{
  "data": [
    {
      "id": 2,
      "clock_in_time": "2025-08-06T23:15:00.000Z",
      "clock_out_time": null,
      "duration": null,
      "created_at": "2025-08-06T23:15:00.000Z"
    }
  ],
  "meta": {
    "current_page": 1,
    "per_page": 10,
    "total_pages": 1,
    "total_count": 1,
    "next_page": null,
    "prev_page": null
  }
}
```

### 👥 Social Features

#### List Users (Discovery)
Get paginated list of all users for follow functionality.

**Endpoint:** `GET /api/v1/users`

**Parameters:**
- `page` (optional): Page number (default: 1)
- `per_page` (optional): Users per page (default: 50, max: 100)

**Request:**
```bash
curl "http://localhost:3000/api/v1/users?page=1&per_page=20"
```

**Response:**
```json
{
  "data": [
    {"id": 1, "name": "Alice", "created_at": "2025-08-05T10:00:00.000Z"},
    {"id": 2, "name": "Bob", "created_at": "2025-08-05T11:00:00.000Z"}
  ],
  "meta": {
    "current_page": 1,
    "per_page": 20,
    "total_pages": 1,
    "total_count": 2,
    "next_page": null,
    "prev_page": null
  }
}
```

#### Follow User
Create a follow relationship between users.

**Endpoint:** `POST /api/v1/follows`

**Request:**
```bash
curl -X POST http://localhost:3000/api/v1/follows \
  -H "Content-Type: application/json" \
  -d '{"follower_id": 1, "followee_id": 2}'
```

**Response:**
```json
{
  "id": 1,
  "follower": {"id": 1, "name": "Alice"},
  "followee": {"id": 2, "name": "Bob"},
  "created_at": "2025-08-05T12:00:00.000Z"
}
```

#### Unfollow User
Remove a follow relationship.

**Endpoint:** `DELETE /api/v1/follows/:id`

**Request:**
```bash
curl -X DELETE http://localhost:3000/api/v1/follows/1
```

**Response:** `204 No Content`

### 🌙 Friends' Sleep Records
**Core Feature**: View sleep records of followed users from the past week, sorted by duration (longest first).

**Endpoint:** `GET /api/v1/users/:user_id/friends/sleep_records`

**Parameters:**
- `limit` (optional): Records per page (default: 50, max: 100)
- `cursor` (optional): Cursor for pagination (format: "duration:id")

**Request:**
```bash
curl "http://localhost:3000/api/v1/users/1/friends/sleep_records?limit=10"
```

**Response:** Mixed records from multiple friends, ordered by sleep duration
```json
{
  "data": [
    {
      "id": 15,
      "clock_in_time": "2025-08-04T21:30:00.000Z",
      "clock_out_time": "2025-08-05T07:30:00.000Z",
      "duration": 36000,
      "created_at": "2025-08-04T21:30:00.000Z",
      "user": {"id": 3, "name": "Charlie"}
    },
    {
      "id": 12,
      "clock_in_time": "2025-08-03T22:00:00.000Z",
      "clock_out_time": "2025-08-04T06:30:00.000Z",
      "duration": 30600,
      "created_at": "2025-08-03T22:00:00.000Z",
      "user": {"id": 2, "name": "Bob"}
    }
  ],
  "meta": {
    "count": 2,
    "limit": 10,
    "has_more": false,
    "next_cursor": null
  }
}
```

**Cursor Pagination Example:**
```bash
# Get next page using cursor from previous response
curl "http://localhost:3000/api/v1/users/1/friends/sleep_records?limit=10&cursor=30600:12"
```

## Error Responses

All endpoints return consistent error responses:

### 404 Not Found
```json
{"error": "User not found"}
```

### 422 Unprocessable Content
```json
{"error": "Validation failed: Name can't be blank"}
```

### 429 Too Many Requests
```json
{"error": "Rate limit exceeded. Try again later."}
```

## API Features

- 🚀 **High Performance**: Response caching (5min TTL) + strategic database indexes
- 📄 **Smart Pagination**: Cursor-based for real-time data, offset-based for stable data
- 🛡️ **Rate Limited**: 100 requests/minute per IP
- ⚡ **Optimized Queries**: N+1 prevention, composite indexes
- 🧪 **Fully Tested**: 89 test cases covering all endpoints and edge cases
```

## Architecture & Scaling

### Database Design
- **Users**: Basic user information
- **SleepRecords**: Sleep sessions with calculated duration  
- **Follows**: User relationship mapping

### Performance Optimizations
- **Database indexes** for fast queries (duration sorting, user lookups, pagination)
- **Cursor-based pagination** for friends' records (consistent real-time results)
- **Offset-based pagination** for personal records (traditional page navigation)
- **Response caching** for friends' sleep records with intelligent cache keys (5-minute TTL)
- **Rate limiting** at 100 requests/minute per IP using Rails built-in feature

### Scalability Strategy
- **Database optimization**: Strategic indexing, query optimization
- **Service layer architecture** for clean separation of concerns
- **Memory caching** for frequently accessed friends' data
- **Future scaling**: Redis cache store, read replicas, background jobs

## Setup

### Using Docker (Recommended)
```bash
# Start PostgreSQL database
docker-compose up -d

# Setup application
bundle install
rails db:create db:migrate
bundle exec rspec  # Run tests
rails server
```

### Manual Setup
```bash
# Install PostgreSQL locally, then:
bundle install
rails db:create db:migrate
bundle exec rspec  # Run tests
rails server
```

## Technology Stack
- Rails 8 API-only application
- PostgreSQL with performance indexes
- Docker Compose for local development
- RSpec test suite (85 tests, full coverage)
- Service layer architecture for business logic