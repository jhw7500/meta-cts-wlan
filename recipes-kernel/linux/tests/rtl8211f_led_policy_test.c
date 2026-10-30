/* Host behavioral fixture for the actual driver functions, not kernel hardware. */
#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <errno.h>

typedef uint16_t u16;
typedef uint32_t u32;
#define BIT(n) (1U << (n))
#define GENMASK(h, l) ((~0U << (l)) & (~0U >> (31 - (h))))
#define ERR_PTR(error) ((void *)(intptr_t)(error))
#define dev_err(dev, ...) ((void)(dev))
#define dev_dbg(dev, ...) ((void)(dev))

enum {
	PHY_INTERFACE_MODE_RGMII,
	PHY_INTERFACE_MODE_RGMII_RXID,
	PHY_INTERFACE_MODE_RGMII_TXID,
	PHY_INTERFACE_MODE_RGMII_ID,
	PHY_INTERFACE_MODE_OTHER,
};

struct device_node {
	bool present;
	bool disable_eee;
	int byte_length;
	int read_error;
	u32 value;
};
struct property { int unused; };
struct device { struct device_node *of_node; };
struct clk { int unused; };
struct rtl821x_priv {
	u16 phycr1;
	u16 phycr2;
	bool has_phycr2;
	struct clk *clk;
};
struct phy_device {
	struct { struct device dev; } mdio;
	void *priv;
	u32 phy_id;
	int interface;
	bool wol_enabled;
};

static struct {
	u16 lcr;
	u16 eee;
	int writes;
	int fail_reg;
	int reset_error;
	int resume_error;
	int resets;
} bus;

static struct property *of_find_property(struct device_node *node,
					const char *name, int *length)
{
	static struct property property;

	if (!node || !node->present || strcmp(name, "realtek,led-config"))
		return NULL;
	if (length)
		*length = node->byte_length;
	return &property;
}

static int of_property_read_u32(struct device_node *node,
				const char *name, u32 *value)
{
	if (!node || !node->present || strcmp(name, "realtek,led-config"))
		return -EINVAL;
	if (node->read_error)
		return node->read_error;
	if (!node->byte_length)
		return -ENODATA;
	if (node->byte_length < 4)
		return -EOVERFLOW;
	/* Like the OF scalar reader, accept extra cells and read the first. */
	*value = node->value;
	return 0;
}

static bool of_property_read_bool(struct device_node *node, const char *name)
{
	return node && node->disable_eee &&
		!strcmp(name, "realtek,eee-led-disable");
}

static int phy_modify_paged(struct phy_device *phydev, int page, u32 reg,
			    u16 mask, u16 value)
{
	u16 *target;

	if (page != 0xd04)
		return 0;
	assert(reg == 0x10 || reg == 0x11);
	bus.writes++;
	if ((int)reg == bus.fail_reg)
		return -EIO;
	target = reg == 0x10 ? &bus.lcr : &bus.eee;
	*target = (*target & ~mask) | value;
	return 0;
}

static int phy_modify_paged_changed(struct phy_device *phydev, int page,
				    u32 reg, u16 mask, u16 value)
{
	return phy_modify_paged(phydev, page, reg, mask, value);
}

static int genphy_soft_reset(struct phy_device *phydev)
{
	bus.resets++;
	if (bus.reset_error)
		return bus.reset_error;
	bus.lcr = 0x6251;
	bus.eee = 0x600f;
	return 0;
}

static int genphy_resume(struct phy_device *phydev)
{
	if (bus.resume_error)
		return bus.resume_error;
	bus.lcr = 0x6251;
	bus.eee = 0x600f;
	return 0;
}

static int clk_prepare_enable(struct clk *clk) { return 0; }
static void msleep(unsigned int milliseconds) { }

#include "driver-under-test.h"

static struct device_node node;
static struct rtl821x_priv priv;
static struct phy_device phy;
static int REDACTED_PUBLIC_EXPORTed;

static void reset_fixture(void)
{
	memset(&bus, 0, sizeof(bus));
	memset(&node, 0, sizeof(node));
	memset(&priv, 0, sizeof(priv));
	memset(&phy, 0, sizeof(phy));
	node.present = true;
	node.disable_eee = true;
	node.byte_length = 4;
	node.value = 0x0279;
	phy.mdio.dev.of_node = &node;
	phy.priv = &priv;
	phy.phy_id = 0x001cc916;
	phy.interface = PHY_INTERFACE_MODE_RGMII_ID;
	bus.lcr = 0x6251;
	bus.eee = 0x600f;
	bus.fail_reg = -1;
}

#define PASS(name) do { REDACTED_PUBLIC_EXPORTed++; printf("PASS: %s\n", name); } while (0)

int main(void)
{
	reset_fixture();
	assert(rtl8211f_config_leds(&phy) == 0);
	assert(bus.lcr == 0x0279 && bus.eee == 0x6001);
	PASS("validated board register settings");

	reset_fixture();
	node.byte_length = 8;
	assert(rtl8211f_config_leds(&phy) == -EINVAL && !bus.writes);
	PASS("multi-cell and 64-bit properties rejected before writes");

	reset_fixture();
	node.byte_length = 0;
	assert(rtl8211f_config_leds(&phy) == -EINVAL && !bus.writes);
	PASS("empty property rejected before writes");

	reset_fixture();
	node.byte_length = 2;
	assert(rtl8211f_config_leds(&phy) == -EINVAL && !bus.writes);
	PASS("partial-cell property rejected before writes");

	reset_fixture();
	node.value = 0;
	assert(rtl8211f_config_leds(&phy) == 0);
	assert(bus.lcr == 0 && bus.eee == 0x6001);
	PASS("explicit zero configuration disables LED outputs");

	reset_fixture();
	bus.lcr = bus.eee = 0xffff;
	assert(rtl8211f_config_leds(&phy) == 0);
	assert(bus.lcr == 0x12fd && bus.eee == 0xfff1);
	PASS("reserved and undocumented bits preserved");

	reset_fixture();
	node.present = false;
	assert(rtl8211f_config_leds(&phy) == 0);
	assert(bus.lcr == 0x6251 && bus.eee == 0x600f && !bus.writes);
	PASS("unconfigured board unchanged");

	reset_fixture();
	phy.mdio.dev.of_node = NULL;
	assert(rtl8211f_config_leds(&phy) == 0 && !bus.writes);
	PASS("missing firmware node unchanged");

	reset_fixture();
	phy.phy_id = 0x001cc878;
	assert(rtl8211f_config_leds(&phy) == 0 && !bus.writes);
	PASS("F-VD model unchanged");

	reset_fixture();
	node.disable_eee = false;
	assert(rtl8211f_config_leds(&phy) == 0);
	assert(bus.lcr == 0x0279 && bus.eee == 0x600f);
	PASS("EEE indication retained unless explicitly disabled");

	reset_fixture();
	node.value = 0x027d;
	assert(rtl8211f_config_leds(&phy) == -EINVAL && !bus.writes);
	PASS("reserved LCR bits rejected");

	reset_fixture();
	node.value = 0x10000;
	assert(rtl8211f_config_leds(&phy) == -EINVAL && !bus.writes);
	PASS("LCR overflow rejected");

	reset_fixture();
	node.read_error = -ENODATA;
	assert(rtl8211f_config_leds(&phy) == -ENODATA && !bus.writes);
	PASS("property read error propagated");

	reset_fixture();
	bus.fail_reg = 0x10;
	assert(rtl8211f_config_leds(&phy) == -EIO);
	assert(bus.lcr == 0x6251 && bus.eee == 0x600f && bus.writes == 1);
	PASS("LCR write error prevents EEE modification");

	reset_fixture();
	bus.fail_reg = 0x11;
	assert(rtl8211f_config_leds(&phy) == -EIO);
	assert(bus.lcr == 0x0279 && bus.eee == 0x600f);
	PASS("EEE write error propagated");

	reset_fixture();
	assert(rtl8211f_config_init(&phy) == 0);
	assert(bus.resets == 1 && bus.lcr == 0x0279 && bus.eee == 0x6001);
	PASS("initialization configures LEDs after soft reset");

	reset_fixture();
	bus.reset_error = -EIO;
	assert(rtl8211f_config_init(&phy) == -EIO && !bus.writes);
	PASS("failed reset prevents LED programming");

	reset_fixture();
	phy.interface = PHY_INTERFACE_MODE_OTHER;
	assert(rtl8211f_config_init(&phy) == 0);
	assert(!bus.resets && bus.lcr == 0x0279 && bus.eee == 0x6001);
	PASS("early non-RGMII path still applies explicit LED policy");

	reset_fixture();
	assert(rtl8211f_resume(&phy) == 0);
	assert(bus.lcr == 0x0279 && bus.eee == 0x6001);
	PASS("resume reapplies policy after power recovery");

	reset_fixture();
	bus.resume_error = -EIO;
	assert(rtl8211f_resume(&phy) == -EIO && !bus.writes);
	PASS("failed resume prevents LED programming");

	reset_fixture();
	node.present = false;
	assert(rtl8211f_config_init(&phy) == 0);
	assert(rtl8211f_resume(&phy) == 0);
	assert(bus.lcr == 0x6251 && bus.eee == 0x600f && !bus.writes);
	PASS("unconfigured initialization and resume preserve defaults");

	printf("%d behavioral cases REDACTED_PUBLIC_EXPORTed\n", REDACTED_PUBLIC_EXPORTed);
	return 0;
}
