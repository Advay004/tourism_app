import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/providers/content_providers.dart';
import '../../core/utils/navigation_utils.dart';
import '../../models/benefit.dart';

class BenefitsScreen extends ConsumerStatefulWidget {
  const BenefitsScreen({super.key});

  @override
  ConsumerState<BenefitsScreen> createState() => _BenefitsScreenState();
}

class _BenefitsScreenState extends ConsumerState<BenefitsScreen> {
  String _selectedCategory = 'All';

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(benefitsProvider.notifier).refresh());
  }

  @override
  Widget build(BuildContext context) {
    final benefits = ref.watch(benefitsProvider);
    final visible = _selectedCategory == 'All'
        ? benefits
        : benefits
            .where((benefit) => benefit.category == _selectedCategory)
            .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: const SafeBackButton(color: Colors.white),
        title: const Text('Member Benefits & Offers'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.read(benefitsProvider.notifier).refresh(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(benefitsProvider.notifier).refresh(),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0758C9), Color(0xFF042E6E)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'EXCLUSIVE PRIVILEGES',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Special Offers & Discounts',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      'Available exclusively for Cherai Tourism Association members',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Explore Categories',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 14),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.9,
                children: [
                  _benefitCategoryTile(
                    Icons.restaurant_rounded,
                    'Restaurants & Dining',
                    'Dining',
                  ),
                  _benefitCategoryTile(
                    Icons.spa_rounded,
                    'Spas & Ayurveda',
                    'Spas',
                  ),
                  _benefitCategoryTile(
                    Icons.holiday_village_rounded,
                    'Banquet Halls',
                    'Halls',
                  ),
                  _benefitCategoryTile(
                    Icons.surfing_rounded,
                    'Adventure & Fun',
                    'Adventure',
                  ),
                  _benefitCategoryTile(
                    Icons.account_balance_rounded,
                    'Museums & Culture',
                    'Culture',
                  ),
                  _benefitCategoryTile(
                    Icons.shopping_bag_rounded,
                    'Shopping & Offers',
                    'Shopping',
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Text(
                    'Active Offers ($_selectedCategory)',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  if (_selectedCategory != 'All')
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _selectedCategory = 'All';
                        });
                      },
                      child: const Text('Reset Filter'),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              for (final benefit in visible) _offerCard(benefit),
              if (visible.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: Text('No active offers in this category')),
                ),
              const SizedBox(height: 24),
              const Text(
                'Partner Highlights',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _partnerLogo('INDRIYA RESORTS', '15% OFF Rooms'),
                  const SizedBox(width: 10),
                  _partnerLogo('MUZIRIS HERITAGE', 'Free Tour Guide'),
                  const SizedBox(width: 10),
                  _partnerLogo('KERALA SPICE ROUTES', '20% OFF Dining'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _benefitCategoryTile(IconData icon, String title, String catKey) {
    final isSelected = _selectedCategory == catKey;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedCategory = isSelected ? 'All' : catKey;
        });
      },
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryLight : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected ? AppColors.primary : AppColors.text,
              size: 28,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected ? AppColors.primary : AppColors.text,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _offerCard(BenefitModel benefit) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  benefit.category,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Spacer(),
              const Icon(Icons.stars, color: AppColors.warning, size: 18),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            benefit.title,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
          ),
          Text(
            benefit.partner,
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            benefit.description,
            style: const TextStyle(fontSize: 13, height: 1.3),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                'Coupon: ${benefit.code}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Redeemed coupon ${benefit.code}')),
                  );
                },
                child: const Text('Redeem Offer'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _partnerLogo(String name, String perk) {
    return Expanded(
      child: Container(
        height: 80,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w900,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              perk,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 9,
                color: AppColors.success,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
