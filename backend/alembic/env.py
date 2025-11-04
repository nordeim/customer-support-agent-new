"""
Alembic migration environment configuration.

This script configures the migration environment to work with SQLAlchemy models.
It sets up the database connection, imports models, and configures the migration context.
"""

import logging
import os
import sys
from logging.config import fileConfig
from pathlib import Path

# Add the backend directory to Python path
sys.path.append(str(Path(__file__).parent.parent))

from sqlalchemy import engine_from_config
from sqlalchemy import pool
from alembic import context

# Import models to ensure they're registered with SQLAlchemy
from app.models import UserORM, SessionORM, MessageORM, MemoryORM
from app.database import Base
from app.config import settings

# Alembic Config object
config = context.config

# Override the database URL from settings if available
if hasattr(settings, 'database_url') and settings.database_url:
    # Convert async SQLite URL to sync for Alembic
    sync_url = settings.database_url.replace("+aiosqlite", "").replace("sqlite+aiosqlite://", "sqlite://")
    config.set_main_option("sqlalchemy.url", sync_url)

# Set up logging
if config.config_file_name is not None:
    fileConfig(config.config_file_name)

# Add model metadata for autogenerate support
target_metadata = Base.metadata

# Set up logging
logger = logging.getLogger('alembic.env')

def get_url():
    """Get database URL from config or settings."""
    url = config.get_main_option("sqlalchemy.url")
    if url:
        return url
    
    # Fallback to settings if not in config
    if hasattr(settings, 'database_url') and settings.database_url:
        return settings.database_url.replace("+aiosqlite", "").replace("sqlite+aiosqlite://", "sqlite://")
    
    # Final fallback to environment or default
    return os.environ.get('DATABASE_URL', 'sqlite:///./data/sqlite/customer_support.db')


def run_migrations_offline() -> None:
    """Run migrations in 'offline' mode.

    This configures the context with just a URL
    and not an Engine, though an Engine is acceptable
    here as well.  By skipping the Engine creation
    we don't even need a DBAPI to be available.

    Calls to context.execute() here emit the given string to the
    script output.

    """
    url = get_url()
    context.configure(
        url=url,
        target_metadata=target_metadata,
        literal_binds=True,
        dialect_opts={"paramstyle": "named"},
        render_as_batch=True,  # Enable batch mode for SQLite compatibility
    )

    with context.begin_transaction():
        context.run_migrations()


def run_migrations_online() -> None:
    """Run migrations in 'online' mode.

    In this scenario we need to create an Engine
    and associate a connection with the context.

    """
    # Override the database URL from settings
    config.set_main_option("sqlalchemy.url", get_url())
    
    connectable = engine_from_config(
        config.get_section(config.config_ini_section, {}),
        prefix="sqlalchemy.",
        poolclass=pool.NullPool,
    )

    with connectable.connect() as connection:
        context.configure(
            connection=connection, 
            target_metadata=target_metadata,
            render_as_batch=True,  # Enable batch mode for SQLite compatibility
            # Add migration support for SQLite specific features
            compare_type=True,
            compare_server_default=True,
        )

        with context.begin_transaction():
            context.run_migrations()


if context.is_offline_mode():
    run_migrations_offline()
else:
    run_migrations_online()