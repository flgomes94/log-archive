# 📦 Log Archive Tool

A command-line tool to archive logs on a scheduled basis by compressing them and storing them in a new directory. This tool helps keep your system clean by removing old logs while maintaining them in a compressed format for future reference.

[![roadmap.sh](https://img.shields.io/badge/roadmap.sh-project-blue)](https://roadmap.sh/projects/log-archive-tool)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

## 🎯 Project Overview

This project is part of the [roadmap.sh DevOps projects](https://roadmap.sh/projects/log-archive-tool). It's designed to help you practice:

- Working with files and directories
- Building CLI tools
- Understanding log management
- System administration basics

## ✨ Features

### Core Features

- ✅ Compress logs into `tar.gz` format
- ✅ Automatic timestamped filenames (`logs_archive_YYYYMMDD_HHMMSS.tar.gz`)
- ✅ Filter logs by age (default: 7 days)
- ✅ Configurable output directory
- ✅ Pattern matching for specific log files
- ✅ Operation history logging

### Advanced Features

- 🔹 Dry-run mode (simulate without executing)
- 🔹 Colorized output for better readability
- 🔹 Compression statistics (original vs compressed size)
- 🔹 Permission validation
- 🔹 Error handling and user-friendly messages
- 🔹 File age calculation

## 📋 Requirements

- Unix-based system (Linux, macOS)
- Bash shell
- Standard utilities: `tar`, `gzip`, `find`, `stat`

## 🚀 Installation

### Quick Install

```bash
# Download the script
curl -O https://raw.githubusercontent.com/flgomes94/log-archive/main/log-archive.sh

# Make it executable
chmod +x log-archive.sh

# Move to PATH (optional)
sudo mv log-archive.sh /usr/local/bin/log-archive
```

### Manual Install

```bash
# Clone the repository
git clone https://github.com/flgomes94/log-archive.git
cd log-archive-tool

# Make executable
chmod +x log-archive.sh

# Create symlink (optional)
sudo ln -s $(pwd)/log-archive.sh /usr/local/bin/log-archive
```

## 💻 Usage

### Basic Usage

```bash
# Archive logs older than 7 days (default)
log-archive /var/log
```

### Advanced Usage

```bash
# Specify output directory
log-archive -o /backup/logs /var/log

# Archive logs older than 30 days
log-archive -d 30 /var/log

# Use custom file pattern
log-archive -p "*.log" /var/log

# Dry-run mode (test without executing)
log-archive --dry-run /var/log

# Combine multiple options
log-archive -d 15 -o ~/backups -p "*.log*" /var/log/apache2
```

### Command-Line Options

| Option                  | Description                      | Default          |
| ----------------------- | -------------------------------- | ---------------- |
| `-o, --output DIR`      | Output directory for archives    | `~/log-archives` |
| `-d, --days NUM`        | Archive logs older than NUM days | `7`              |
| `-p, --pattern PATTERN` | File pattern to match            | `*.log*`         |
| `-n, --dry-run`         | Simulate without executing       | `false`          |
| `-h, --help`            | Show help message                | -                |

## 📊 Example Output

```
╔════════════════════════════════════════════════════════════╗
║           📦 Log Archive Tool                              ║
╚════════════════════════════════════════════════════════════╝

[INFO] Searching for files to archive...
[INFO] Directory: /var/log
[INFO] Pattern: *.log*
[INFO] Minimum age: 7 days

[SUCCESS] Found 15 file(s) totaling 2.5MB

[INFO] Creating archive: logs_archive_20241006_143052.tar.gz
[SUCCESS] Archive created successfully!

[INFO] Details:
     Archive: /home/user/log-archives/logs_archive_20241006_143052.tar.gz
     Files: 15
     Original size: 2.5MB
     Compressed size: 245KB
     Compression: 90%

[SUCCESS]    Archiving completed successfully!
[INFO] Operation history: /home/user/log-archives/archive_history.log
```

## Testing

### Create a Test Environment

```bash
# Create test directory
mkdir -p ~/test-logs
cd ~/test-logs

# Create fake logs with different ages
touch -t 202401010000 old-log-1.log
touch -t 202402150000 old-log-2.log
touch -t 202403200000 medium-log.log
touch current.log

# Test with dry-run
log-archive --dry-run ~/test-logs

# Execute for real
log-archive ~/test-logs

# Verify results
ls -lh ~/log-archives/
tar -tzf ~/log-archives/logs_archive_*.tar.gz
```

## 📁 Project Structure

```
log-archive-tool/
├── log-archive.sh          # Main script
├── README.md               # This file
├── LICENSE                 # MIT License
└── examples/
    ├── basic-usage.sh      # Basic examples
    └── advanced-usage.sh   # Advanced examples
```

## 🔧 Configuration

### Default Settings

The script uses these default settings:

- **Output directory**: `~/log-archives`
- **Minimum age**: 7 days
- **File pattern**: `*.log*`
- **History log**: `~/log-archives/archive_history.log`

### Modify Defaults

Edit the script's configuration section:

```bash
# Configuration defaults
ARCHIVE_DIR="$HOME/log-archives"
LOG_FILE="$HOME/log-archives/archive_history.log"
DAYS_OLD=7
PATTERN="*.log*"
```

## 🔄 Automation with Cron

Schedule automatic archiving:

```bash
# Edit crontab
crontab -e

# Add entry (runs daily at 2 AM)
0 2 * * * /usr/local/bin/log-archive /var/log >> /var/log/log-archive.log 2>&1

# Weekly archiving (Sundays at 3 AM)
0 3 * * 0 /usr/local/bin/log-archive -d 30 /var/log

# Monthly archiving with custom output
0 4 1 * * /usr/local/bin/log-archive -d 60 -o /backup/monthly /var/log
```

## 🛡️ Permissions

### For System Logs

```bash
# Run with sudo for /var/log
sudo log-archive /var/log

# Or add user to adm group
sudo usermod -aG adm $USER
```

### For User Logs

```bash
# No special permissions needed
log-archive ~/application/logs
```

## 🎨 Customization Ideas

### Delete Logs After Archiving

Add after successful archive creation:

```bash
while IFS= read -r file; do
    rm -f "$source_dir/$file"
done < "$temp_list"
```

### Email Notifications

Requires `mailutils`:

```bash
echo "Archive created: $archive_name" | \
    mail -s "Log Archive Notification" admin@example.com
```

### Upload to Cloud Storage

Using AWS S3:

```bash
aws s3 cp "$archive_path" s3://my-bucket/logs/
```

## 🐛 Troubleshooting

### Common Issues

**Permission Denied**

```bash
# Solution: Run with sudo or check permissions
sudo log-archive /var/log
```

**Command Not Found**

```bash
# Solution: Ensure dependencies are installed
sudo apt-get install tar gzip findutils  # Debian/Ubuntu
sudo yum install tar gzip findutils      # RHEL/CentOS
```

**No Files Found**

```bash
# Solution: Adjust days or pattern
log-archive -d 1 -p "*.log" /var/log
```

## 📚 Learn More

- [roadmap.sh Log Archive Tool Project](https://roadmap.sh/projects/log-archive-tool)
- [GNU tar Manual](https://www.gnu.org/software/tar/manual/)
- [Bash Scripting Guide](https://www.gnu.org/software/bash/manual/)
- [Log Management Best Practices](https://en.wikipedia.org/wiki/Log_management)

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## 📝 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 👤 Author

Your Name

- GitHub: [@flgomes94](https://github.com/flgomes94)
- Project Link: [https://github.com/flgomes94/log-archive](https://github.com/flgomes94/log-archive)

## 🙏 Acknowledgments

- [roadmap.sh](https://roadmap.sh) for the project idea
- The open-source community for inspiration

---

**Note**: This is a learning project from [roadmap.sh](https://roadmap.sh/projects/log-archive-tool). Always test thoroughly before using in production environments.
