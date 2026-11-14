import 'package:flutter/material.dart';

import '../../models/pet.dart';
import '../../core/constants/game_constants.dart';
import 'pet_canvas.dart';

class PetFaceAvatar extends StatelessWidget {
  final PetSpecies species;
  final double size;

  const PetFaceAvatar({super.key, required this.species, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size / 2),
        child: OverflowBox(
          minWidth: size * 2.2,
          maxWidth: size * 2.2,
          minHeight: size * 2.2,
          maxHeight: size * 2.2,
          alignment: const Alignment(0.0, -0.45),
          child: PetCanvas(
            pet: Pet(
              id: 'face_${species.id}',
              name: species.name,
              species: species,
              level: 15,
            ),
            size: size * 2.2,
          ),
        ),
      ),
    );
  }
}
