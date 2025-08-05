# Good Night Sleep Tracking Application

A Rails API application for tracking users' sleep patterns with social features like following friends and viewing their sleep records.

## Overview

Social sleep tracking app where users can:
- Clock in/out to track their sleep sessions
- Follow other users to see their sleep activity
- View friends' sleep records from the past week, sorted by duration

## API Endpoints

### Sleep Tracking
- `POST /api/v1/sleep_records` - Clock in/out (returns all user's sleep records)
- `GET /api/v1/users/:user_id/sleep_records` - Get user's sleep history (paginated)

### Social Features  
- `GET /api/v1/users` - List users for discovery
- `POST /api/v1/follows` - Follow a user
- `DELETE /api/v1/follows/:id` - Unfollow a user
- `GET /api/v1/users/:user_id/friends/sleep_records` - View friends' sleep records from past week

### Example Request/Response

**Clock In/Out:**
```bash
POST /api/v1/sleep_records
{ "user_id": 123 }
```

```json
[
  {
    "id": 1,
    "clock_in_time": "2025-08-03T22:00:00Z",
    "clock_out_time": "2025-08-04T06:00:00Z",
    "duration": 28800,
    "created_at": "2025-08-03T22:00:00Z"
  }
]
```

**Friends' Sleep Records:**
```bash
GET /api/v1/users/123/friends/sleep_records?limit=50
```

```json
{
  "data": [
    {
      "id": 15,
      "duration": 32400,
      "clock_in_time": "2025-08-03T22:00:00Z",
      "clock_out_time": "2025-08-04T07:00:00Z",
      "user": { "id": 456, "name": "Alice" }
    }
  ],
  "meta": { "count": 1, "has_more": false }
}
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