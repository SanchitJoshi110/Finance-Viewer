import 'package:flutter/material.dart';

class FirmCard extends StatelessWidget {
  final String name;
  final String? gstNo;
  final String? station;
  final VoidCallback onTap;

  const FirmCard({
    super.key,
    required this.name,
    required this.onTap,
    this.gstNo,
    this.station,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black87),
                    ),
                    if (station != null && station!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        station!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                    if (gstNo != null && gstNo!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        '# GSTIN: $gstNo',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(Icons.chevron_right, size: 18, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
