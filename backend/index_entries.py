"""
CLI script to backfill indexing for existing diary entries.
Processes entries that have not yet been embedded, generating chunks + embeddings.

Usage:
    python index_entries.py              # Index all unindexed entries
    python index_entries.py --dry-run    # Preview what would be indexed
    python index_entries.py --force      # Re-index ALL entries (model change)
    python index_entries.py --user UID   # Index only one user's entries
    python index_entries.py --retry      # Retry failed embeddings only

Never deletes or modifies original diary entries.
Records processing errors without exposing diary text.
"""

import asyncio
import argparse
import sys
import os

# Ensure we can import from the backend directory
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from indexing_service import indexing_service
from config import settings, validate_rag_config
from database import chunk_collection


async def show_diagnostics():
    """Show current configuration and collection status."""
    print("\n" + "=" * 60)
    print("  RAG Indexing Diagnostics")
    print("=" * 60)

    # Config check
    errors = validate_rag_config()
    if errors:
        print("\n[!] Configuration issues:")
        for e in errors:
            print(f"    {e}")
    else:
        print(f"\n[OK] Gemini API key configured")
        print(f"     Embedding model: {settings.EMBEDDING_MODEL}")
        print(f"     Embedding dims:  {settings.EMBEDDING_DIMENSIONS}")
        print(f"     LLM model:        {settings.LLM_MODEL}")
        print(f"     Vector index:     {settings.VECTOR_INDEX_NAME}")

    # Collection stats
    total_chunks = await chunk_collection.count_documents({})
    indexed_chunks = await chunk_collection.count_documents({"indexed": True})
    unindexed_chunks = await chunk_collection.count_documents({"indexed": False})

    print(f"\n     Diary chunks collection:")
    print(f"       Total:       {total_chunks}")
    print(f"       Indexed:    {indexed_chunks}")
    print(f"       Unindexed:  {unindexed_chunks}")

    print("=" * 60 + "\n")


async def main():
    parser = argparse.ArgumentParser(
        description="Index diary entries for RAG semantic search"
    )
    parser.add_argument(
        "--dry-run", action="store_true",
        help="Preview without making changes"
    )
    parser.add_argument(
        "--force", action="store_true",
        help="Re-index ALL entries (use when embedding model changes)"
    )
    parser.add_argument(
        "--user", type=str, default=None,
        help="Index only one user's entries (by Firebase UID)"
    )
    parser.add_argument(
        "--retry", action="store_true",
        help="Retry embedding for previously failed chunks only"
    )
    parser.add_argument(
        "--diagnostics", action="store_true",
        help="Show configuration and collection status, then exit"
    )
    args = parser.parse_args()

    if args.diagnostics:
        await show_diagnostics()
        return

    # Validate config before proceeding
    errors = validate_rag_config()
    if errors:
        print("\n[!] Cannot proceed — configuration issues:")
        for e in errors:
            print(f"    {e}")
        print("\nAdd GEMINI_API_KEY to backend/.env and try again.")
        print("Get a free key from: https://aistudio.google.com/apikey")
        sys.exit(1)

    if args.retry:
        print("\n[Retry] Retrying failed embeddings...")
        count = await indexing_service.retry_unindexed_chunks(user_id=args.user)
        print(f"\n[Done] Re-embedded {count} chunks")
        return

    print(f"\n{'[Dry Run] ' if args.dry_run else ''}Indexing diary entries...")
    if args.user:
        print(f"  User filter: {args.user}")
    if args.force:
        print("  Mode: FORCE re-index (all entries)")

    result = await indexing_service.index_all_entries(
        user_id=args.user,
        dry_run=args.dry_run,
        force_reindex=args.force,
    )

    print("\n" + "-" * 40)
    print("  Indexing Summary")
    print("-" * 40)
    print(f"  Total entries:  {result['total_entries']}")
    print(f"  Indexed:        {result['indexed']}")
    print(f"  Skipped:        {result['skipped']}")
    print(f"  Failed:         {result['failed']}")
    print(f"  Dry run:        {result['dry_run']}")
    print("-" * 40)

    if result["failed"] > 0:
        print(f"\n[!] {result['failed']} entries failed indexing.")
        print("    Run with --retry to attempt re-embedding failed chunks.")

    print("\nDone.")


if __name__ == "__main__":
    asyncio.run(main())
