#!/bin/bash

# ============================================================================
# Log Archive Tool
# Compresses and archives old system logs
# ============================================================================

set -e  # Exit on error

# Output colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Default settings
ARCHIVE_DIR="$HOME/log-archives"
LOG_FILE="$HOME/log-archives/archive_history.log"
DAYS_OLD=7
PATTERN="*.log*"
DRY_RUN=false

# ============================================================================
# Helper Functions
# ============================================================================

print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

show_usage() {
    cat << EOF
Usage: $(basename "$0") [OPTIONS] <log-directory>

Compresses and archives old logs in tar.gz format

OPTIONS:
    -o, --output DIR        Output directory (default: ~/log-archives)
    -d, --days NUM         Archive logs older than NUM days (default: 7)
    -p, --pattern PATTERN   File pattern to match (default: *.log*)
    -n, --dry-run          Simulate without executing
    -h, --help             Show this help message

EXAMPLES:
    $(basename "$0") /var/log
    $(basename "$0") -d 30 -o /backup/logs /var/log
    $(basename "$0") --dry-run /var/log/apache2
    $(basename "$0") -p "*.log" /var/log

EOF
    exit 0
}

log_operation() {
    local message="$1"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[$timestamp] $message" >> "$LOG_FILE"
}

check_dependencies() {
    local deps=("tar" "gzip" "find")
    for cmd in "${deps[@]}"; do
        if ! command -v "$cmd" &> /dev/null; then
            print_error "Command '$cmd' not found. Please install it first."
            exit 1
        fi
    done
}

create_archive_dir() {
    if [ ! -d "$ARCHIVE_DIR" ]; then
        print_info "Creating archive directory: $ARCHIVE_DIR"
        mkdir -p "$ARCHIVE_DIR"
    fi
}

get_file_age_days() {
    local file="$1"
    local file_time=$(stat -c %Y "$file" 2>/dev/null || stat -f %m "$file" 2>/dev/null)
    local current_time=$(date +%s)
    local age_seconds=$((current_time - file_time))
    local age_days=$((age_seconds / 86400))
    echo "$age_days"
}

count_files_to_archive() {
    local source_dir="$1"
    local count=0
    
    while IFS= read -r -d '' file; do
        local age=$(get_file_age_days "$file")
        if [ "$age" -ge "$DAYS_OLD" ]; then
            ((count++))
        fi
    done < <(find "$source_dir" -type f -name "$PATTERN" -print0 2>/dev/null)
    
    echo "$count"
}

get_archive_filename() {
    local timestamp=$(date '+%Y%m%d_%H%M%S')
    echo "logs_archive_${timestamp}.tar.gz"
}

get_human_size() {
    local bytes=$1
    if [ "$bytes" -lt 1024 ]; then
        echo "${bytes}B"
    elif [ "$bytes" -lt 1048576 ]; then
        echo "$(( bytes / 1024 ))KB"
    elif [ "$bytes" -lt 1073741824 ]; then
        echo "$(( bytes / 1048576 ))MB"
    else
        echo "$(( bytes / 1073741824 ))GB"
    fi
}

# ============================================================================
# Main Archiving Function
# ============================================================================

archive_logs() {
    local source_dir="$1"
    local archive_name=$(get_archive_filename)
    local archive_path="$ARCHIVE_DIR/$archive_name"
    local temp_list="/tmp/log-archive-$$.txt"
    local file_count=0
    local total_size=0
    
    print_info "Searching for files to archive..."
    print_info "Directory: $source_dir"
    print_info "Pattern: $PATTERN"
    print_info "Minimum age: $DAYS_OLD days"
    echo ""
    
    # Create list of files to archive
    > "$temp_list"
    
    while IFS= read -r -d '' file; do
        local age=$(get_file_age_days "$file")
        
        if [ "$age" -ge "$DAYS_OLD" ]; then
            local size=$(stat -c %s "$file" 2>/dev/null || stat -f %z "$file" 2>/dev/null)
            total_size=$((total_size + size))
            ((file_count++))
            
            # Save path relative to source_dir
            local rel_path="${file#$source_dir/}"
            echo "$rel_path" >> "$temp_list"
            
            if [ "$DRY_RUN" = true ]; then
                print_info "  [DRY-RUN] $file ($(get_human_size $size), $age days)"
            fi
        fi
    done < <(find "$source_dir" -type f -name "$PATTERN" -print0 2>/dev/null)
    
    # Check if files were found
    if [ "$file_count" -eq 0 ]; then
        print_warning "No files found to archive."
        rm -f "$temp_list"
        return 1
    fi
    
    print_success "Found $file_count file(s) totaling $(get_human_size $total_size)"
    echo ""
    
    if [ "$DRY_RUN" = true ]; then
        print_warning "Dry-run mode active. No files were created."
        rm -f "$temp_list"
        return 0
    fi
    
    # Create tar.gz file
    print_info "Creating archive: $archive_name"
    
    if tar -czf "$archive_path" -C "$source_dir" -T "$temp_list" 2>/dev/null; then
        local archive_size=$(stat -c %s "$archive_path" 2>/dev/null || stat -f %z "$archive_path" 2>/dev/null)
        local compression_ratio=$(( 100 - (archive_size * 100 / total_size) ))
        
        print_success "Archive created successfully!"
        echo ""
        print_info "Details:"
        echo "    Archive: $archive_path"
        echo "    Files: $file_count"
        echo "    Original size: $(get_human_size $total_size)"
        echo "    Compressed size: $(get_human_size $archive_size)"
        echo "    Compression: ${compression_ratio}%"
        
        # Log operation
        log_operation "Archive created: $archive_name | Files: $file_count | Size: $(get_human_size $archive_size) | Source: $source_dir"
        
    else
        print_error "Failed to create tar.gz file"
        rm -f "$temp_list"
        return 1
    fi
    
    rm -f "$temp_list"
    return 0
}

# ============================================================================
# Argument Parsing
# ============================================================================

SOURCE_DIR=""

while [[ $# -gt 0 ]]; do
    case $1 in
        -o|--output)
            ARCHIVE_DIR="$2"
            shift 2
            ;;
        -d|--days)
            DAYS_OLD="$2"
            shift 2
            ;;
        -p|--pattern)
            PATTERN="$2"
            shift 2
            ;;
        -n|--dry-run)
            DRY_RUN=true
            shift
            ;;
        -h|--help)
            show_usage
            ;;
        *)
            if [ -z "$SOURCE_DIR" ]; then
                SOURCE_DIR="$1"
            else
                print_error "Unknown argument: $1"
                show_usage
            fi
            shift
            ;;
    esac
done

# ============================================================================
# Validations
# ============================================================================

if [ -z "$SOURCE_DIR" ]; then
    print_error "Log directory not specified"
    echo ""
    show_usage
fi

if [ ! -d "$SOURCE_DIR" ]; then
    print_error "Directory does not exist: $SOURCE_DIR"
    exit 1
fi

if [ ! -r "$SOURCE_DIR" ]; then
    print_error "No read permission: $SOURCE_DIR"
    exit 1
fi

# ============================================================================
# Main
# ============================================================================

echo ""
echo "╔════════════════════════════════════════════════════════════╗"
echo "║              Log Archive Tool                              ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

check_dependencies
create_archive_dir

if archive_logs "$SOURCE_DIR"; then
    echo ""
    print_success "   Archiving completed successfully!"
    
    if [ "$DRY_RUN" = false ]; then
        print_info "Operation history: $LOG_FILE"
    fi
else
    echo ""
    print_warning "No operations performed"
fi

echo ""