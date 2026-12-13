#!/bin/bash
set -e
cd "$(dirname "$0")"
pandoc report.md -s --css style.css --embed-resources -o report.html
wkhtmltopdf --enable-local-file-access report.html report.pdf
rm -f report.html
echo "Built report.pdf"
