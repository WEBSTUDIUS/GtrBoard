#include "NAMBridge.h"

#include <cmath>
#include <cstdio>
#include <mutex>
#include <numbers>
#include <stdexcept>
#include "Vendor/NAM/get_dsp.h"
// AudioDSPTools uses these two iPlug constants in its standalone headers.
namespace iplug { inline constexpr double PI = std::numbers::pi; }
namespace dsp { inline constexpr int DEFAULT_BLOCK_SIZE = 256; }
#include "Vendor/ResamplingContainer/ResamplingContainer.h"

namespace
{
constexpr int blockSize = dsp::DEFAULT_BLOCK_SIZE;
std::mutex resamplerSetup;
using Resampler = dsp::ResamplingContainer<double, 2>;
}

struct GTRNAM
{
    std::unique_ptr<nam::DSP> left;
    std::unique_ptr<nam::DSP> right;
    std::unique_ptr<Resampler> resampler;

    void process(double **input, double **output, int frames)
    {
        left->process(input, output, frames);
        right->process(input + 1, output + 1, frames);
    }
};

GTRNAM *gtr_nam_create(const char *path, double sampleRate, char *error, size_t errorSize)
{
    try
    {
        auto model = std::make_unique<GTRNAM>();
        nam::DspLoadOptions options;
        options.prewarm = false;
        nam::dspData configuration;
        model->left = nam::get_dsp(std::filesystem::path(path), configuration, options);
        if (!model->left)
            throw std::runtime_error("The NAM model could not be created.");
        if (model->left->NumInputChannels() != 1 || model->left->NumOutputChannels() != 1)
            throw std::runtime_error("Choose a mono input, mono output NAM model.");
        model->right = nam::get_dsp(configuration, options);
        if (!model->right)
            throw std::runtime_error("The NAM model could not be created.");

        double modelRate = model->left->GetExpectedSampleRate();
        if (modelRate == -1)
            modelRate = 48000;
        if (!std::isfinite(modelRate) || modelRate < 8000 || modelRate > 384000 ||
            !std::isfinite(sampleRate) || sampleRate < 8000 || sampleRate > 384000)
            throw std::runtime_error("Unsupported NAM or audio device sample rate.");

        if (modelRate != sampleRate)
        {
            const std::lock_guard lock(resamplerSetup);
            model->resampler = std::make_unique<Resampler>(modelRate);
            model->resampler->Reset(sampleRate, 1024);
        }
        const int modelBlockSize = static_cast<int>(std::ceil(blockSize * modelRate / sampleRate));
        model->left->Reset(modelRate, modelBlockSize);
        model->right->Reset(modelRate, modelBlockSize);
        return model.release();
    }
    catch (const std::exception &exception)
    {
        std::snprintf(error, errorSize, "%s", exception.what());
        return nullptr;
    }
}

void gtr_nam_destroy(GTRNAM *model)
{
    delete model;
}

int gtr_nam_latency(const GTRNAM *model)
{
    return model->resampler ? model->resampler->GetLatency() : 0;
}

void gtr_nam_process(GTRNAM *model, double *left, double *right, int frames)
{
    for (int offset = 0; offset < frames; offset += blockSize)
    {
        const int count = std::min(blockSize, frames - offset);
        double *channels[] = {left + offset, right + offset};
        if (model->resampler)
            model->resampler->ProcessBlock(channels, channels, count,
                [model](double **input, double **output, int length) {
                    model->process(input, output, length);
                });
        else
            model->process(channels, channels, count);
    }
}
