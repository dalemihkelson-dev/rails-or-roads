// Khronos validation runs outside Blender on the actual exported bytes.
const fs = require("node:fs");
const path = require("node:path");
const { validateBytes } = require("gltf-validator");

async function main() {
  const directory = process.argv[2];
  const queue = JSON.parse(fs.readFileSync(path.join(__dirname, "queue.json"), "utf8"));
  const reports = {};
  for (const { id, model } of queue) {
    const bytes = fs.readFileSync(path.join(directory, id, "model.glb"));
    const report = await validateBytes(new Uint8Array(bytes), { uri: `${id}/model.glb` });
    if (report.issues.numErrors || report.issues.numWarnings) {
      throw new Error(JSON.stringify({ id, issues: report.issues }, null, 2));
    }
    const gltf = JSON.parse(bytes.subarray(20, 20 + bytes.readUInt32LE(12)));
    const info = report.info;
    if (!info.totalTriangleCount || !info.materialCount || info.hasDefaultScene !== true) {
      throw new Error(`${id}: missing geometry, materials or default scene`);
    }
    const textures = gltf.images || [];
    const expectedTextures = model === "station" ? 1 : 0;
    if (textures.length !== expectedTextures ||
        textures.some(image => image.mimeType !== "image/png" || !Number.isInteger(image.bufferView)) ||
        info.resources.some(resource => resource.storage === "external")) {
      throw new Error(`${id}: unexpected texture storage or count`);
    }
    const animations = gltf.animations || [];
    const channels = animations.flatMap(animation => animation.channels);
    if (model === "train") {
      const channel = channels[0];
      const sampler = animations[0]?.samplers[channel?.sampler];
      const time = gltf.accessors[sampler?.input];
      if (!channel || animations.length !== 1 || channels.length !== 1 ||
          channel.target.path !== "translation" || gltf.nodes[channel.target.node].name !== id ||
          time.count < 3 || time.max[0] - time.min[0] < 0.9) {
        throw new Error(`${id}: invalid Shunt translation animation`);
      }
    } else if (channels.length) {
      throw new Error(`${id}: unexpected animation channels`);
    }
    reports[id] = {
      triangles: info.totalTriangleCount,
      materials: info.materialCount,
      embeddedTextures: textures.length,
      channels: channels.map(channel => channel.target.path),
      errors: report.issues.numErrors,
      warnings: report.issues.numWarnings
    };
  }
  fs.writeFileSync(path.join(directory, "gltf-validation.json"), JSON.stringify(reports, null, 2));
}

main().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
