"""
Database configuration and client management for Opus-BioLens.
Connects to MongoDB Atlas using PyMongo with credentials loaded from environment variables.
"""

import os
import logging
from typing import Optional, Tuple
from pathlib import Path
from dotenv import load_dotenv
from pymongo import MongoClient
from pymongo.database import Database
from pymongo.errors import ConnectionFailure, ServerSelectionTimeoutError, PyMongoError

# Configure logger
logger = logging.getLogger(__name__)

# Load environment variables from .env file if present
ENV_PATH = Path(__file__).resolve().parent / ".env"
load_dotenv(dotenv_path=ENV_PATH)

# Environment configuration
MONGODB_URI: Optional[str] = os.getenv("MONGODB_URI")
DATABASE_NAME: str = os.getenv("DATABASE_NAME", "biolens")

# Connection timeouts in milliseconds (defaults to 3000ms to avoid blocking requests)
SERVER_SELECTION_TIMEOUT_MS: int = int(os.getenv("MONGODB_TIMEOUT_MS", "3000"))
CONNECT_TIMEOUT_MS: int = int(os.getenv("MONGODB_CONNECT_TIMEOUT_MS", "3000"))

# Singleton client instance
_client: Optional[MongoClient] = None


def get_client() -> Optional[MongoClient]:
    """
    Get or initialize the MongoClient singleton.
    Returns None if MONGODB_URI is not configured.
    """
    global _client
    if _client is not None:
        return _client

    if not MONGODB_URI or not MONGODB_URI.strip():
        logger.warning("MONGODB_URI environment variable is not set. Database operations will be disabled.")
        return None

    try:
        # Sensible timeouts prevent hanging during Atlas network disruptions
        _client = MongoClient(
            MONGODB_URI,
            serverSelectionTimeoutMS=SERVER_SELECTION_TIMEOUT_MS,
            connectTimeoutMS=CONNECT_TIMEOUT_MS,
            appname="Opus-BioLens-Backend"
        )
        logger.info("MongoDB client initialized successfully.")
        return _client
    except PyMongoError as e:
        # Never log raw URI or credentials
        logger.error(f"Failed to initialize MongoDB client: {type(e).__name__}")
        return None


def get_database() -> Optional[Database]:
    """
    Get the configured database instance.
    Returns None if client is unavailable.
    """
    client = get_client()
    if client is None:
        return None
    return client[DATABASE_NAME]


def ping_database() -> Tuple[bool, str]:
    """
    Check connectivity to MongoDB Atlas by pinging the admin database.
    Returns a tuple of (is_connected: bool, status_message: str).
    Ensures no credentials or sensitive URLs are revealed in the message.
    """
    client = get_client()
    if client is None:
        return False, "MONGODB_URI not configured"

    try:
        # Ping the server to verify active connection
        client.admin.command("ping")
        return True, "connected"
    except (ServerSelectionTimeoutError, ConnectionFailure) as e:
        logger.warning(f"MongoDB ping failed: {type(e).__name__}")
        return False, f"connection_timeout: {type(e).__name__}"
    except PyMongoError as e:
        logger.warning(f"MongoDB ping error: {type(e).__name__}")
        return False, f"error: {type(e).__name__}"
    except Exception as e:
        logger.warning(f"Unexpected error while pinging database: {type(e).__name__}")
        return False, "unavailable"


def close_database() -> None:
    """Close the MongoDB client connection."""
    global _client
    if _client is not None:
        try:
            _client.close()
            logger.info("MongoDB connection closed.")
        except Exception as e:
            logger.warning(f"Error closing MongoDB connection: {type(e).__name__}")
        finally:
            _client = None
