use std::cmp::Ordering;

use anyhow::Result;
use image::{GenericImageView, ImageReader, Rgba};

use crate::asm::MachineCode;

#[derive(Debug, Clone, Copy)]
pub struct Color {
    pub red: u8,
    pub green: u8,
    pub blue: u8,
    pub alpha: u8,
    pub id: u8,
}

pub struct Palette {
    id_length: u8,
    colors: Vec<Color>,
}

impl Palette {
    pub fn base() -> Palette {
        let colors = vec![
            // FULLBLACK
            Color {
                red: 0,
                green: 0,
                blue: 0,
                alpha: 255,
                id: 0b0000,
            },
            // P1_BASE
            Color {
                red: 22,
                green: 188,
                blue: 215,
                alpha: 255,
                id: 0b0001,
            },
            // P1_SHADE
            Color {
                red: 40,
                green: 158,
                blue: 158,
                alpha: 255,
                id: 0b0010,
            },
            // P2_BASE
            Color {
                red: 237,
                green: 95,
                blue: 180,
                alpha: 255,
                id: 0b0011,
            },
            // P2_SHADE
            Color {
                red: 197,
                green: 75,
                blue: 116,
                alpha: 255,
                id: 0b0100,
            },
            // SHIP_BASE
            Color {
                red: 204,
                green: 204,
                blue: 204,
                alpha: 255,
                id: 0b0101,
            },
            // SHIP_SHADE
            Color {
                red: 165,
                green: 165,
                blue: 165,
                alpha: 255,
                id: 0b0110,
            },
            // EXPLOSION_BRIGHT
            Color {
                red: 252,
                green: 222,
                blue: 103,
                alpha: 255,
                id: 0b0111,
            },
            // EXPLOSION_MID
            Color {
                red: 247,
                green: 173,
                blue: 61,
                alpha: 255,
                id: 0b1000,
            },
            // EXPLOSION_DIM
            Color {
                red: 249,
                green: 87,
                blue: 172,
                alpha: 62,
                id: 0b1001,
            },
            // P1_DAMAGED
            Color {
                red: 14,
                green: 56,
                blue: 56,
                alpha: 255,
                id: 0b1010,
            },
            // P2_DAMAGED
            Color {
                red: 94,
                green: 36,
                blue: 36,
                alpha: 255,
                id: 0b1011,
            },
            // SPACE
            Color {
                red: 14,
                green: 14,
                blue: 30,
                alpha: 255,
                id: 0b1100,
            },
            // STAR_SHADE
            Color {
                red: 54,
                green: 48,
                blue: 66,
                alpha: 255,
                id: 0b1101,
            },
            // FULLWHITE
            Color {
                red: 255,
                green: 255,
                blue: 255,
                alpha: 255,
                id: 0b1110,
            },
            // METEOR_DARK
            Color {
                red: 127,
                green: 127,
                blue: 127,
                alpha: 255,
                id: 0b1111,
            },
        ];
        Palette {
            id_length: 4,
            colors,
        }
    }

    pub fn match_color(&self, color: &Rgba<u8>) -> Option<Color> {
        self.colors
            .iter()
            .find(|c| {
                let red = color.0[0];
                let green = color.0[1];
                let blue = color.0[2];
                let alpha = color.0[3];
                c.red == red && c.green == green && c.blue == blue && c.alpha == alpha
            })
            .copied()
    }

    pub fn convert_image(&self, path: &str) -> Result<Vec<MachineCode>> {
        let image = image::open(path)?;
        let mut pixels: Vec<_> = image
            .pixels()
            .map(|(x, y, c)| {
                (
                    x,
                    y,
                    self.match_color(&c).ok_or_else(|| {
                        anyhow::anyhow!("Pixel at {x} {y} in file {path} not a valid color")
                    }),
                )
            })
            .collect();
        pixels.sort_unstable_by(|(x1, y1, _), (x2, y2, _)| x1.cmp(x2).then_with(|| y1.cmp(y2)));
        let mut assembled = Vec::new();

        println!("{:?}", image.pixels().collect::<Vec<_>>());

        let mut i = 0u8;
        let mut current_word = 0u16;
        let pixels_per_word = 16 / self.id_length;

        for (x, y, pixel) in pixels {
            let color = pixel?;
            current_word |= (color.id as u16) << (self.id_length * i);
            i += 1;
            if i >= pixels_per_word {
                assembled.push(MachineCode::new(
                    current_word,
                    format!("image: {x} {y} {path}"),
                ));
                i = 0;
                current_word = 0;
            }
        }

        Ok(assembled)
    }
}
